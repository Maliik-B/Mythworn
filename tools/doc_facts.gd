extends RefCounted
## The figures the README and the architecture notes state, read where they stand and held to the
## code. This file only reads and compares: the truths a row is set against are computed by the
## tool that owns them and handed in (the content linter for most, the combat harness for the counts
## of its own verification, the roster test for how many checks passed), and the rows live here so
## the three of them read the same sentences.
##
## A row is one sentence: the document, a regular expression with one capture (the figure), which
## truth it is set against, who computes that truth, and how it compares. The default, "stated", reads
## the words in front of the figure: "more than N" (and "more than a quarter") holds while the truth
## is above it, "about N" while it is within a tenth of the truth either way, and anything else
## exactly. A row can force "exact" (a threshold that is itself the figure: "more than 25 cards" is
## where the hunt's line sits) or compare a list of names. A row whose regular expression matches
## nowhere is a finding: the sentence was reworded and nothing holds that figure any more. The same
## truth stated in two places must read the same in both.
##
## A number is read as digits, with or without commas, or as a word ("three", "eleven", "none"), or as
## a fraction word ("quarter"). The world a check is handed is plain data:
##   "docs"        document path -> its text (line ends as LF)
##   "truths"      truth key -> number, or a list of names
##   "scene_nodes" scene path -> how many nodes the file holds (a file of one node is laid out in code)
##   "autoloads"   the autoloads whose script is under res://scripts/autoloads/
##   "listing"     directory -> {"files", "dirs"} as the disk lists them, for the links
## The truths the linter cannot hold are computed from these (screens, the autoloads the document
## names as carrying the weight) so a planted world changes them with its documents.

const README := "README.md"
const ARCHITECTURE := "docs/ARCHITECTURE.md"
const DOCS: Array[String] = [README, ARCHITECTURE]

const WORDS := {
	"none": 0, "no": 0, "zero": 0, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6,
	"seven": 7, "eight": 8, "nine": 9, "ten": 10, "eleven": 11, "twelve": 12, "thirteen": 13,
	"fourteen": 14, "fifteen": 15, "sixteen": 16, "seventeen": 17, "eighteen": 18, "nineteen": 19,
	"twenty": 20, "thirty": 30, "forty": 40, "fifty": 50, "sixty": 60,
	"quarter": 0.25, "third": 1.0 / 3.0, "half": 0.5,
}

## How near an "about" figure has to be to the truth, as a share of it.
const ABOUT := 0.1

## Figures that are not held, and why. A figure inside the span a pattern matches is left out of the
## count of figures no row holds. Each is [document, pattern, reason].
const NOT_HELD: Array = [
	["README.md", "Passion starts at 47", "the Passion a recorded clip's fight was set up with, a caption"],
	["README.md", "Godot 4\\.4", "the engine version the project is built on"],
	["docs/ARCHITECTURE.md", "Slay the Spire 2", "another game's title"],
	["docs/ARCHITECTURE.md", "its 2023 change", "a year"],
	["docs/ARCHITECTURE.md", "calls step 1", "the number of a step in the list just above"],
	["README.md", "exits 0", "an exit code"],
	["docs/ARCHITECTURE.md", "exits [01]", "an exit code"],
]

## Who computes a row's truth.
const LINTER := "linter"
const HARNESS := "harness"
const ROSTER := "roster"


## The two documents' text, read from the project folder, with LF line ends.
static func read_docs() -> Dictionary:
	var out := {}
	for doc in DOCS:
		out[doc] = FileAccess.get_file_as_string("res://" + doc).replace("\r\n", "\n")
	return out


static func make_row(id: String, doc: String, pattern: String, truth: String, owner: String,
		cmp: String = "stated") -> Dictionary:
	return {"id": id, "doc": doc, "pattern": pattern, "truth": truth, "owner": owner, "cmp": cmp}


## Every row, in the order the documents state them.
static func rows() -> Array:
	return [
		# --- the README ---
		make_row("readme tests", README, "more than ([\\d,]+) automated tests", "checks", ROSTER),
		make_row("readme rng lines", README, "the streams, ([\\d,]+) lines", "rng_lines", LINTER),
		make_row("readme streams", README, "feeds (\\w+) separate streams", "streams", LINTER),
		make_row("readme stream names", README, "separate streams \\(([^)]+)\\)", "stream_names", LINTER, "names"),
		make_row("readme route seeds", README, "For (\\d+) seeds under", "route_seeds", LINTER),
		make_row("readme route configurations", README, "seeds under (\\w+) realm configurations", "route_configs", LINTER),
		make_row("readme comparisons", README, "(?:about )?([\\d,]+) comparisons", "verify_sum", HARNESS),
		make_row("readme loadouts", README, "across ([\\d,]+) fixed loadouts", "loadouts", HARNESS),
		make_row("readme sampled fights", README, "loadouts and (?:about )?([\\d,]+) more sampled", "sampled_fights", HARNESS),
		make_row("readme rules", README, "runs (\\d+) rules over it", "rules", LINTER),
		make_row("readme rules with a case", README, "All (\\d+) rules have such a case", "rules", LINTER),
		make_row("readme assertions", README, "more than ([\\d,]+) assertions", "checks", ROSTER),
		make_row("readme lean bonus", README, "by (\\d+)% at a leaning tier", "zone_lean", LINTER),
		make_row("readme extreme bonus", README, "and (\\d+)% at an extreme", "zone_extreme", LINTER),
		make_row("readme split at an extreme", README, "(\\w+) of three at an extreme", "split_extreme", LINTER),
		make_row("readme split out of", README, "\\w+ of (\\w+) at an extreme", "split_total", LINTER),
		make_row("readme split at a lean", README, "(\\w+) of three at a leaning tier", "split_lean", LINTER),
		make_row("readme split at steady", README, "(\\w+) at Steady", "split_steady", LINTER),
		make_row("readme tiers", README, "(\\w+) tiers sit along it", "tiers", LINTER),
		make_row("readme tier names", README, "tiers sit along it: ([^.]+)\\.", "tier_names", LINTER, "names"),
		make_row("readme energy", README, "(\\w+) energy, a hand of", "energy", LINTER),
		make_row("readme hand", README, "a hand of (\\w+),", "hand", LINTER),
		make_row("readme cards", README, "It has (?:about )?([\\d,]+) cards", "cards", LINTER),
		make_row("readme relics", README, "cards, (?:more than )?([\\d,]+) relics", "relics", LINTER),
		make_row("readme enemies", README, "relics, ([\\d,]+) enemies", "enemies", LINTER),
		make_row("readme titles", README, "enemies, ([\\d,]+) titles", "titles", LINTER),
		make_row("readme consumables", README, "titles, ([\\d,]+) consumables", "consumables", LINTER),
		make_row("readme companions", README, "consumables, (\\w+) companions", "companions", LINTER),
		make_row("readme events", README, "and ([\\d,]+) written events", "events", LINTER),
		make_row("readme titles worn", README, "wears up to (\\w+) titles", "title_slots", LINTER),
		make_row("readme share of the code", README, "[Mm]ore than a (\\w+) of the code", "tools_share", LINTER),
		# --- the architecture notes ---
		make_row("architecture autoloads", ARCHITECTURE, "are (\\w+) autoloads in", "autoloads", LINTER),
		make_row("architecture autoloads that carry the weight", ARCHITECTURE, "(\\w+) of them carry the weight",
			"autoloads_heavy", LINTER),
		make_row("architecture the other autoloads", ARCHITECTURE, "The other (\\w+) are small", "autoloads_other", LINTER),
		make_row("architecture diagram", ARCHITECTURE, "Events, (\\w+) (?:smaller|small) ones", "autoloads_other", LINTER),
		make_row("architecture streams", ARCHITECTURE, "derives (\\w+) generators from the run seed", "streams", LINTER),
		make_row("architecture stream names", ARCHITECTURE, "from the run seed: ([^.]+)\\.", "stream_names", LINTER, "names"),
		make_row("architecture crossing streams", ARCHITECTURE, "derives (\\w+) more streams of its own", "crossing_streams", LINTER),
		make_row("architecture saved streams", ARCHITECTURE, "the (\\w+) streams' states are saved", "streams", LINTER),
		make_row("architecture tiers", ARCHITECTURE, "gives the (\\w+) tiers the README names", "tiers", LINTER),
		make_row("architecture checks", ARCHITECTURE, "More than ([\\d,]+) checks, all passing", "checks", ROSTER),
		make_row("architecture rules", ARCHITECTURE, "`content_linter` \\| (\\d+) rules", "rules", LINTER),
		make_row("architecture known findings", ARCHITECTURE, "with (\\w+) known findings", "known_findings", LINTER),
		make_row("architecture known cards", ARCHITECTURE, "listed in the tool: (\\w+) cards that nothing grants",
			"known_findings", LINTER),
		make_row("architecture hunt hit points", ARCHITECTURE, "a dummy with ([\\d,]+) HP", "hunt_hp", LINTER),
		make_row("architecture hunt cards", ARCHITECTURE, "plays more than ([\\d,]+) cards", "hunt_cards", LINTER, "exact"),
		make_row("architecture hunt energy", ARCHITECTURE, "ends with more than ([\\d,]+) energy", "hunt_energy", LINTER, "exact"),
		make_row("architecture route seeds", ARCHITECTURE, "for (\\d+) seeds under", "route_seeds", LINTER),
		make_row("architecture route configurations", ARCHITECTURE, "seeds under (\\w+) realm configurations",
			"route_configs", LINTER),
		make_row("architecture pledges", ARCHITECTURE, "It reads the (\\w+) pledges from", "pledges", LINTER),
		make_row("architecture plans", ARCHITECTURE, "up to ([\\d,]+) plans a decision", "plans", LINTER),
		make_row("architecture verify sets", ARCHITECTURE, "`--verify` plays (\\w+) sets of fights", "verify_sets", LINTER),
		make_row("architecture loadouts", ARCHITECTURE, "fixed: ([\\d,]+) loadouts against", "loadouts", HARNESS),
		make_row("architecture fights", ARCHITECTURE, "loadouts against ([\\d,]+) fights", "fights", HARNESS),
		make_row("architecture cards checked", ARCHITECTURE, "that is (?:about )?([\\d,]+) cards", "verify_cards", HARNESS),
		make_row("architecture enemy turns checked", ARCHITECTURE, "(?:about )?[\\d,]+ cards and ([\\d,]+) enemy turns",
			"verify_turns", HARNESS),
		make_row("architecture bars", ARCHITECTURE, "(\\w+) enemies are built this way", "multi_bar", LINTER),
		make_row("architecture screens built in code", ARCHITECTURE, "In (\\w+) of the \\w+ screens the layout",
			"screens_in_code", LINTER),
		make_row("architecture screens", ARCHITECTURE, "of the (\\w+) screens the layout", "screens", LINTER),
		make_row("architecture screens laid out", ARCHITECTURE, "as the other (\\w+) do", "screens_laid_out", LINTER),
		make_row("architecture combat scene lines", ARCHITECTURE, "the largest at (?:about )?([\\d,]+) lines",
			"combat_scene_lines", LINTER),
		make_row("architecture unheard signals", ARCHITECTURE, "More than a (\\w+) of its signals are emitted",
			"signals_unheard", LINTER),
	]


# ============================================================
# Reading a figure
# ============================================================

## A figure's value: digits with or without commas, a number word, or a fraction word. NAN when it
## is none of them.
static func parse_value(token: String) -> float:
	var t := token.strip_edges().to_lower()
	if WORDS.has(t):
		return float(WORDS[t])
	var digits := t.replace(",", "")
	if digits.is_valid_float():
		return digits.to_float()
	return NAN


## A list of names as a sentence writes it ("a, b, c and d"), lower case, in order.
static func parse_names(text: String) -> Array:
	var out: Array = []
	for part in text.replace(" and ", ", ").split(","):
		var s := part.strip_edges().to_lower()
		if s != "":
			out.append(s)
	return out


## How a figure is stated, from the words just before it: "more_than" after "more than " (or "more
## than a "), "about" after "about ", otherwise "exact".
static func form_before(text: String, pos: int) -> String:
	var before := text.substr(maxi(0, pos - 12), mini(pos, 12)).to_lower()
	if before.ends_with("more than ") or before.ends_with("more than a "):
		return "more_than"
	if before.ends_with("about "):
		return "about"
	return "exact"


## Whether a stated figure holds against the truth under the form it was stated in.
static func compare(form: String, stated: float, truth: float) -> bool:
	match form:
		"more_than":
			return truth > stated
		"about":
			return absf(stated - truth) <= absf(truth) * ABOUT
	return absf(stated - truth) < 0.000001


static func _compile(pattern: String) -> RegEx:
	var re := RegEx.new()
	if re.compile(pattern) != OK:
		return null
	return re


## Every place a row's pattern matches in a text: the whole match, the figure and where it stands,
## and the form it is stated in.
static func find_all(row: Dictionary, text: String) -> Array:
	var out: Array = []
	var re := _compile(row["pattern"])
	if re == null:
		return out
	for m in re.search_all(text):
		var raw := m.get_string(1)
		if raw == "":
			continue
		var excerpt := m.get_string(0).strip_edges()
		if excerpt.length() > 70:
			excerpt = excerpt.substr(0, 70) + "..."
		# A qualifier that opens the matched sentence reaches the figure at its end: "about 44,000 cards
		# and 12,000 enemy turns" states both as about.
		var form := form_before(text, m.get_start(1))
		if form == "exact":
			var lead := m.get_string(0).to_lower()
			if lead.begins_with("about "):
				form = "about"
			elif lead.begins_with("more than "):
				form = "more_than"
		out.append({"raw": raw, "excerpt": excerpt, "start": m.get_start(1), "end": m.get_end(1), "form": form})
	return out


# ============================================================
# The truths a world derives for itself
# ============================================================

## The truths of a world with the ones it works out from its own files and documents added: how many
## screens there are and how many are laid out in code (a scene file of one node is one that is built
## in code), the autoloads, and the ones the architecture notes name as carrying the weight.
static func derive(world: Dictionary) -> Dictionary:
	var t: Dictionary = world.get("truths", {}).duplicate()
	if world.has("scene_nodes"):
		var screens: int = world["scene_nodes"].size()
		var in_code := 0
		for path in world["scene_nodes"]:
			if int(world["scene_nodes"][path]) <= 1:
				in_code += 1
		t["screens"] = screens
		t["screens_in_code"] = in_code
		t["screens_laid_out"] = screens - in_code
	if world.has("autoloads"):
		var names: Array = world["autoloads"]
		var heavy := heavy_autoloads(world.get("docs", {}).get(ARCHITECTURE, ""), names)
		t["autoloads"] = names.size()
		t["autoloads_heavy"] = heavy
		t["autoloads_other"] = names.size() - heavy
	return t


## How many autoloads the architecture notes list as the ones that carry the weight: the bullets
## right under the sentence that says so, each led by an autoload's name in backticks.
static func heavy_autoloads(architecture: String, autoloads: Array) -> int:
	var lines := architecture.split("\n")
	var i := 0
	while i < lines.size() and not lines[i].contains("carry the weight"):
		i += 1
	var count := 0
	i += 1
	while i < lines.size() and (lines[i].begins_with("- `") or lines[i].strip_edges() == ""):
		if lines[i].begins_with("- `"):
			var name := lines[i].substr(3, lines[i].find("`", 3) - 3)
			if autoloads.has(name):
				count += 1
		elif count > 0:
			break
		i += 1
	return count


# ============================================================
# The check
# ============================================================

## The findings for the rows `owner` computes the truth of: each sentence its pattern finds is
## compared with the truth, and a pattern that finds nothing is a finding. With owner "linter" the
## links and anchors are held too, a pattern is looked for in every row whoever computes it, and
## the same truth stated in two places must read the same. Rows whose truth the world lacks are a
## finding for their owner, never skipped.
static func check(world: Dictionary, owner: String) -> Array[String]:
	var out := check_rows(rows(), world, owner)
	if owner == LINTER:
		out.append_array(check_links(world))
	return out


## The same check over rows handed in, with no links: the reading and comparing, which a check of the
## tools themselves runs on made-up sentences.
static func check_rows(row_list: Array, world: Dictionary, owner: String) -> Array[String]:
	var out: Array[String] = []
	var docs: Dictionary = world.get("docs", {})
	var truths := derive(world)
	var seen := {}  # truth key -> [[document, stated, excerpt]]
	for row in row_list:
		var mine: bool = row["owner"] == owner
		if not mine and owner != LINTER:
			continue
		var doc: String = row["doc"]
		var text: String = docs.get(doc, "")
		var hits := find_all(row, text)
		if hits.is_empty():
			out.append("%s: no sentence matches the row '%s', so nothing holds that figure now" % [doc, row["id"]])
			continue
		var key: String = row["truth"]
		for h in hits:
			var stated := NAN
			var is_names: bool = row["cmp"] == "names"
			if not is_names:
				stated = parse_value(h["raw"])
				if is_nan(stated):
					out.append("%s: '%s' (%s) holds a figure that cannot be read: '%s'" % [
						doc, h["excerpt"], row["id"], h["raw"]])
					continue
				if not seen.has(key):
					seen[key] = []
				seen[key].append([doc, stated, h["excerpt"]])
			if not mine:
				continue
			if not truths.has(key):
				out.append("%s: '%s' (%s) is set against a figure that was not computed: %s" % [
					doc, h["excerpt"], row["id"], key])
				continue
			if is_names:
				if parse_names(h["raw"]) != _lower(truths[key]):
					out.append("%s: '%s' (%s) lists %s and the code has %s" % [
						doc, h["excerpt"], row["id"], parse_names(h["raw"]), _lower(truths[key])])
				continue
			var form: String = h["form"] if row["cmp"] == "stated" else "exact"
			if not compare(form, stated, float(truths[key])):
				out.append("%s: '%s' (%s) says %s%s and the code has %s" % [
					doc, h["excerpt"], row["id"], _form_words(form), _num(stated), _num(float(truths[key]))])
	for key in seen:
		var values: Array = []
		for s in seen[key]:
			if not values.has(s[1]):
				values.append(s[1])
		if values.size() > 1:
			var where: Array = []
			for s in seen[key]:
				where.append("%s says %s" % [s[0], _num(s[1])])
			out.append("%s is stated in more than one place and they differ (%s)" % [key, "; ".join(where)])
	return out


static func _lower(names) -> Array:
	var out: Array = []
	for n in names:
		out.append(String(n).to_lower())
	return out


static func _form_words(form: String) -> String:
	return {"more_than": "more than ", "about": "about "}.get(form, "")


## A figure as the documents write it: whole numbers with no decimal, a share as a fraction.
static func _num(v: float) -> String:
	if absf(v - roundf(v)) < 0.000001:
		return str(int(roundf(v)))
	return "%.3f" % v


# ============================================================
# The figures no row holds
# ============================================================

## The text with fenced code, inline code, link targets, web addresses and the numbers that start a
## numbered list line blanked to spaces, so every offset stays where it was.
static func plain(text: String) -> String:
	var lines := text.split("\n")
	var fenced := false
	var kept: Array = []
	for line in lines:
		if line.strip_edges().begins_with("```"):
			fenced = not fenced
			kept.append(" ".repeat(line.length()))
		elif fenced:
			kept.append(" ".repeat(line.length()))
		else:
			kept.append(line)
	var out := "\n".join(kept)
	for pattern in ["`[^`\\n]*`", "\\]\\([^)\\n]*\\)", "https?://[^\\s)]+", "(?m)^[ \\t]*\\d+\\.(?=[ \\t])"]:
		out = _blank(out, pattern)
	return out


static func _blank(text: String, pattern: String) -> String:
	var re := _compile(pattern)
	if re == null:
		return text
	var out := ""
	var at := 0
	for m in re.search_all(text):
		out += text.substr(at, m.get_start() - at) + " ".repeat(m.get_end() - m.get_start())
		at = m.get_end()
	return out + text.substr(at)


## The figures written as digits in the two documents that no row holds and no entry of NOT_HELD
## excuses, as [document, the figure, the line it stands on]. Information, not a failure.
static func untracked_digits(world: Dictionary) -> Array:
	var out: Array = []
	var docs: Dictionary = world.get("docs", {})
	var digit := _compile("(?<![\\w.])\\d+(?:,\\d{3})*(?:\\.\\d+)?(?!\\w)")
	for doc in DOCS:
		var text: String = docs.get(doc, "")
		var shown := plain(text)
		var covered: Array = []  # [start, end]
		for row in rows():
			if row["doc"] == doc:
				for h in find_all(row, text):
					covered.append([h["start"], h["end"]])
		for entry in NOT_HELD:
			if entry[0] == doc:
				var re := _compile(entry[1])
				for m in re.search_all(shown):
					covered.append([m.get_start(), m.get_end()])
		for m in digit.search_all(shown):
			var inside := false
			for span in covered:
				if m.get_start() >= span[0] and m.get_end() <= span[1]:
					inside = true
					break
			if not inside:
				var line_start := shown.rfind("\n", m.get_start()) + 1
				var line_end := shown.find("\n", m.get_start())
				var line := shown.substr(line_start, (line_end if line_end >= 0 else shown.length()) - line_start)
				out.append([doc, m.get_string().strip_edges(), line.strip_edges()])
	return out


# ============================================================
# Links, images and anchors
# ============================================================

## Every relative link and image in a document: [target path from the project folder ("" for a link
## inside the document itself), the anchor, the text as written]. Web addresses and mail links are
## left out.
static func links(doc: String, text: String) -> Array:
	var out: Array = []
	var re := _compile("!?\\[[^\\]]*\\]\\(([^)\\s]+)\\)")
	var base := doc.get_base_dir()
	for m in re.search_all(plain_keep_targets(text)):
		var raw := m.get_string(1)
		if raw.begins_with("http://") or raw.begins_with("https://") or raw.begins_with("mailto:"):
			continue
		var path := raw
		var anchor := ""
		var hash_at := raw.find("#")
		if hash_at >= 0:
			path = raw.substr(0, hash_at)
			anchor = raw.substr(hash_at + 1)
		out.append([_resolve(base, path), anchor, raw])
	return out


## The text with fenced code and inline code blanked and nothing else, so a link is read with its
## target.
static func plain_keep_targets(text: String) -> String:
	var lines := text.split("\n")
	var fenced := false
	var kept: Array = []
	for line in lines:
		if line.strip_edges().begins_with("```"):
			fenced = not fenced
			kept.append(" ".repeat(line.length()))
		elif fenced:
			kept.append(" ".repeat(line.length()))
		else:
			kept.append(line)
	return _blank("\n".join(kept), "`[^`\\n]*`")


## A target joined to the folder of the document that holds it, with "." and ".." settled. "" when the
## target is empty (a link to a heading of the same document).
static func _resolve(base: String, path: String) -> String:
	if path == "":
		return ""
	var parts: Array = []
	for seg in (base + "/" + path).split("/"):
		if seg == "" or seg == ".":
			continue
		if seg == "..":
			if not parts.is_empty():
				parts.pop_back()
			continue
		parts.append(seg)
	return "/".join(parts)


## The folders a world has to list for its links: each target's own folder and every one above it.
static func link_dirs(docs: Dictionary) -> Array:
	var dirs: Array = [""]
	for doc in DOCS:
		for l in links(doc, docs.get(doc, "")):
			var d := String(l[0]).get_base_dir()
			while d != "" and not dirs.has(d):
				dirs.append(d)
				d = d.get_base_dir()
	return dirs


## A heading's anchor by GitHub's rule: lower case, markup dropped, anything but letters, digits,
## hyphens, underscores and spaces removed, spaces turned to hyphens.
static func slug(heading: String) -> String:
	var s := heading.strip_edges()
	var link := _compile("\\[([^\\]]*)\\]\\([^)]*\\)")
	s = link.sub(s, "$1", true)
	var out := ""
	for ch in s.to_lower():
		if ch == " ":
			out += "-"
		elif ch == "-" or ch == "_" or ch.unicode_at(0) > 127 \
				or (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			out += ch
	return out


## The anchors of a document's headings, a second heading of the same words getting "-1", "-2".
static func anchors(text: String) -> Array:
	var out: Array = []
	var count := {}
	var heading := _compile("^#{1,6}[ \\t]+(.+?)[ \\t]*#*$")
	var fenced := false
	for line in text.split("\n"):
		if line.strip_edges().begins_with("```"):
			fenced = not fenced
			continue
		if fenced:
			continue
		var m := heading.search(line)
		if m == null:
			continue
		var base := slug(m.get_string(1).replace("`", "").replace("*", ""))
		var n: int = count.get(base, 0)
		count[base] = n + 1
		out.append(base if n == 0 else "%s-%d" % [base, n])
	return out


## Whether a path stands in the listing exactly as written, letter for letter (a Windows disk answers
## to any case, a Linux clone to one).
static func exists_exactly(listing: Dictionary, path: String) -> bool:
	if path == "":
		return true
	var parts := path.split("/")
	var dir := ""
	for i in parts.size():
		var entry: Dictionary = listing.get(dir, {})
		var last := i == parts.size() - 1
		var names: Array = entry.get("dirs", []) + (entry.get("files", []) if last else [])
		if not names.has(parts[i]):
			return false
		dir = parts[i] if dir == "" else dir + "/" + parts[i]
	return true


## The findings for the links, images and anchors of both documents.
static func check_links(world: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var docs: Dictionary = world.get("docs", {})
	var listing: Dictionary = world.get("listing", {})
	for doc in DOCS:
		var text: String = docs.get(doc, "")
		for l in links(doc, text):
			var target: String = l[0]
			var shown := "[%s]" % l[2]
			if not exists_exactly(listing, target):
				out.append("%s: the link %s points at '%s', which is not in the folder under that exact name" % [
					doc, shown, target])
				continue
			if l[1] == "":
				continue
			var inside: String = text if target == "" else docs.get(target, "")
			if target != "" and not docs.has(target):
				out.append("%s: the link %s names an anchor in '%s', a document this check does not read" % [
					doc, shown, target])
			elif not anchors(inside).has(l[1]):
				out.append("%s: the link %s names the anchor '#%s' and no heading of %s has it" % [
					doc, shown, l[1], doc if target == "" else target])
	return out
