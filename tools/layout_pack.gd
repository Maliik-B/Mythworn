extends Node
## Packs the static nodes a screen's script builds into its scene file, owned by the root, with
## their properties, styles and layout as the code left them, so nothing is copied by hand.
## Run (headless is fine):
##   godot --headless --path . res://tools/layout_pack.tscn --quit-after 600 -- --scene=<res://...tscn> --list
##   godot --headless --path . res://tools/layout_pack.tscn --quit-after 600 -- --scene=<res://...tscn> --names=<file> --out=<res://...tscn> [--verify]
## `--list` makes the screen and prints every node its script built, as a child-index path from the
## root (`13/0/1`), its class and its text. The names file then says what each is, one per line:
##   0 = Background        a node, by its path, and the name it has in the scene file
##   13/0/1 = %Subtitle    a leading % makes it a unique name, reached as `%Subtitle`
##   1-12 = skip           a range of siblings (the last number of the path) left to the code
## Every node is named or skipped; one that is neither stops the run and is listed, so none is
## dropped by accident. `--check=<scene>` instead of `--out` compares a scene file already on disk
## (one edited by hand after it was written) with the built screen and prints each difference.
## `--out` writes the scene (give a scratch path first and read it). `--verify` then loads the
## written file without entering the tree and compares it with the built screen, node by node,
## property by property.
##
## What the file written holds, so it needs no repair by hand:
##  - The root's node block and the lines that declare the resources it uses are the scene's own,
##    line for line, as the file had them (the script keeps its id and uid). Only `load_steps` and
##    the new sub-resources are the engine's. A header uid the file did not have is not added.
##  - A child's layout_mode is written as the editor writes it: 1 (anchors) for a child of a plain
##    Control or of the root that has any anchor off zero, which is how the editor reads a child
##    anchored by code (a 0 there shows as unanchored "position" mode); 2 (container) for a child of
##    a container, left as it is; 0 (position) for a child of a plain Control with every anchor at
##    zero. No child is given `anchors_preset`: loading it resets grow to "both", a real difference.
##    The same rule is applied to the built screen before a check, so a file that holds a 0 where
##    the rule says 1 is reported.
##
## What the comparison reads: both sides' stored properties (the union of the two lists, so a theme
## override or a metadata entry the file sets and the screen never did is reported, and so is one the
## screen set and the file lacks), a node's script (by path), its groups, its name, class, children
## in order. Every difference is printed as DIFFERS and fails the check. No difference is allowed:
## `layout_mode` and `anchors_preset`, the two editor-only properties a file could differ in, agree
## with the built screen once the mode is written by the rule above and no child carries a preset, so
## a file that differs in either is a real difference. Line ends inside a string are read as one kind.
##
## Not compared: a control's position and size (they follow from the anchors and offsets, which are),
## a signal connection (the script makes each one, as it did before), the place of a node the names
## file skips among its siblings, and whether two controls share one style or hold two equal ones,
## which matters only to a script that changes a style while the screen is up.
##
## Carries: the nodes' names, classes, order, properties, theme overrides, styles, a shader's code,
## anchors and offsets, the root's script. Does not carry, and the builder does by hand in the
## script: the `@onready` references that replace the building code, signal connections, anything
## the script reads at run time (a ProfileManager value, a label made from `PauseMenu.mute_label()`),
## which the file holds as the value it had when the screen was built, and the place of a skipped
## node among its siblings, which the script restores with `move_child`.

var _names := {}    # child-index path -> the name it is given
var _skips := []    # [parent path, first index, last index]


func _ready() -> void:
	await get_tree().process_frame  # the root is still adding this scene's own nodes
	var scene_path := ""
	var names_file := ""
	var out := ""
	var list := false
	var verify := false
	var check := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--scene="):
			scene_path = arg.substr(8)
		elif arg.begins_with("--names="):
			names_file = arg.substr(8)
		elif arg.begins_with("--out="):
			out = arg.substr(6)
		elif arg == "--list":
			list = true
		elif arg == "--verify":
			verify = true
		elif arg.begins_with("--check="):
			check = arg.substr(8)
	var packed := load(scene_path) as PackedScene
	if packed == null:
		print("LAYOUT PACK: no scene at %s" % scene_path)
		get_tree().quit(1)
		return
	var original := FileAccess.get_file_as_string(scene_path)
	var root := packed.instantiate()
	get_tree().root.add_child(root)
	if list:
		_list(root, "")
		get_tree().quit(0)
		return
	if names_file == "" or (out == "" and check == "") or not _read_names(names_file):
		print("LAYOUT PACK: give --names=<file> and --out=<scene> or --check=<scene>, or --list.")
		get_tree().quit(1)
		return
	var unnamed: Array[String] = []
	_name_nodes(root, "", root, unnamed)
	if not unnamed.is_empty():
		print("LAYOUT PACK: these nodes are neither named nor skipped:")
		for line in unnamed:
			print("  " + line)
		get_tree().quit(1)
		return
	_set_layout_modes(root, root)
	if check != "":
		get_tree().quit(0 if _verify_file(root, check) else 1)
		return
	root.scene_file_path = ""
	var result := PackedScene.new()
	var ok := result.pack(root) == OK and ResourceSaver.save(result, out) == OK
	if not ok:
		print("LAYOUT PACK: could not write %s" % out)
		get_tree().quit(1)
		return
	_keep_original(out, original)
	print("LAYOUT PACK: wrote %s (%d nodes)" % [out, _count(root, root)])
	if verify:
		get_tree().quit(0 if _verify_file(root, out) else 1)
		return
	get_tree().quit(0)


## Loads a scene file without entering the tree and compares it with the built screen (whose kept
## nodes `_name_nodes` has just marked), printing each difference. `--check=<file>` does this alone,
## for a file edited by hand after it was written.
func _verify_file(root: Node, file: String) -> bool:
	var diffs: Array[String] = []
	var loaded := ResourceLoader.load(file, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if loaded == null:
		print("LAYOUT PACK: could not load %s" % file)
		return false
	var again := loaded.instantiate()
	compare(root, again, root.name, root, diffs)
	for d in diffs:
		print("  DIFFERS " + d)
	print("LAYOUT PACK: %s" % ("verified, the file holds what the script built" if diffs.is_empty() \
		else "%d differences" % diffs.size()))
	again.free()
	return diffs.is_empty()


func _list(node: Node, path: String) -> void:
	var i := 0
	for child in node.get_children():
		var p := str(i) if path == "" else path + "/" + str(i)
		var text: String = child.get("text") if "text" in child else ""
		print("%s%s  %s  \"%s\"" % ["  ".repeat(p.count("/")), p, child.get_class(), text.left(40)])
		_list(child, p)
		i += 1


func _read_names(file: String) -> bool:
	if not FileAccess.file_exists(file):
		return false
	for raw in FileAccess.get_file_as_string(file).split("\n"):
		var line := raw.split("#")[0].strip_edges()
		if line == "" or not "=" in line:
			continue
		var path := line.get_slice("=", 0).strip_edges()
		var name_text := line.get_slice("=", 1).strip_edges()
		if name_text == "skip":
			var parent := path.rsplit("/", true, 1)[0] if "/" in path else ""
			var last := path.get_slice("/", path.count("/"))
			_skips.append([parent, int(last.get_slice("-", 0)), int(last.get_slice("-", 1))])
		else:
			_names[path] = name_text
	return true


func _skipped(path: String) -> bool:
	var parent := path.rsplit("/", true, 1)[0] if "/" in path else ""
	var index := int(path.get_slice("/", path.count("/")))
	for s in _skips:
		if s[0] == parent and index >= s[1] and index <= s[2]:
			return true
	return false


## Names each built node and makes the root its owner; what is skipped keeps no owner and is not saved.
func _name_nodes(node: Node, path: String, root: Node, unnamed: Array[String]) -> void:
	var i := 0
	for child in node.get_children():
		var p := str(i) if path == "" else path + "/" + str(i)
		i += 1
		if _skipped(p):
			continue
		if not _names.has(p):
			unnamed.append("%s  %s" % [p, child.get_class()])
			continue
		var wanted: String = _names[p]
		child.name = wanted.trim_prefix("%")
		child.owner = root
		child.unique_name_in_owner = wanted.begins_with("%")
		if String(child.name) != wanted.trim_prefix("%"):
			unnamed.append("%s  the name %s is already taken by a sibling" % [p, wanted])
		_name_nodes(child, p, root, unnamed)


func _count(node: Node, root: Node) -> int:
	var n := 1
	for child in node.get_children():
		if child.owner == root:
			n += _count(child, root)
	return n


## Gives each kept child the layout mode the editor would write for it (see the header). A child
## of a container, and the root, are left as the engine reports them.
func _set_layout_modes(node: Node, root: Node) -> void:
	for child in node.get_children():
		if child.owner != root:
			continue
		if child is Control and node is Control and not (node is Container) and _anchored(child):
			child.set("layout_mode", 1)
		_set_layout_modes(child, root)


func _anchored(c: Control) -> bool:
	return c.anchor_left != 0.0 or c.anchor_top != 0.0 or c.anchor_right != 0.0 or c.anchor_bottom != 0.0


## Puts back what the engine rewrote: the root's node block and the lines that declare the
## resources, with their ids and uids, are the original's, and a header uid the file lacked is left
## off. What stays the engine's is `load_steps` and the sub-resources.
func _keep_original(out: String, original: String) -> void:
	var text := FileAccess.get_file_as_string(out)
	var head := text.split("\n")[0]
	if not original.split("\n")[0].contains("uid=") and head.contains(" uid=\""):
		var from := head.find(" uid=\"")
		text = head.substr(0, from) + head.substr(head.find("\"", from + 6) + 1) + text.substr(head.length())
	text = without_child_presets(restore_root(text, original))
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string(text)


## The written scene with the original's root block and resource lines in place of its own.
static func restore_root(written: String, original: String) -> String:
	var kept := original.replace("\r\n", "\n").split("\n")
	var lines := written.replace("\r\n", "\n").split("\n")
	var originals := {}  # path -> the original's declaring line
	for line in kept:
		if line.begins_with("[ext_resource "):
			originals[_attr(line, "path")] = line
	var swaps := {}  # the id the engine gave -> the id the original had
	var result := PackedStringArray()
	for line in lines:
		if line.begins_with("[ext_resource ") and originals.has(_attr(line, "path")):
			var old_line: String = originals[_attr(line, "path")]
			swaps[_attr(line, "id")] = _attr(old_line, "id")
			line = old_line
		result.append(line)
	for i in result.size():
		if not result[i].begins_with("[ext_resource "):
			result[i] = _remap(result[i], swaps)
	var own := _root_span(result)
	var theirs := _root_span(kept)
	if own.y > own.x and theirs.y > theirs.x:
		result = result.slice(0, own.x) + kept.slice(theirs.x, theirs.y) + result.slice(own.y)
	return "\n".join(result)


## The scene with the `anchors_preset` line taken out of every node but the root. The engine writes
## one for a child in anchors mode, and loading it resets the child's grow to "both", where the
## anchors alone leave it as the code had it. The root's block is the original's and is not touched.
static func without_child_presets(text: String) -> String:
	var result := PackedStringArray()
	var in_child := false
	for line in text.split("\n"):
		if line.begins_with("["):
			in_child = line.begins_with("[node ") and " parent=" in line
		if in_child and line.begins_with("anchors_preset = "):
			continue
		result.append(line)
	return "\n".join(result)


## The lines [from, to) of the root node's block: its header to the line before the next block,
## less the blank lines that end it. (0, 0) if there is none.
static func _root_span(lines: PackedStringArray) -> Vector2i:
	for i in lines.size():
		var line: String = lines[i]
		if line.begins_with("[node ") and not " parent=" in line:
			var end := i + 1
			while end < lines.size() and not String(lines[end]).begins_with("["):
				end += 1
			while end > i + 1 and String(lines[end - 1]).strip_edges() == "":
				end -= 1
			return Vector2i(i, end)
	return Vector2i(0, 0)


static func _attr(line: String, key: String) -> String:
	var at := line.find(" %s=\"" % key)
	if at < 0:
		return ""
	var from := at + key.length() + 3
	return line.substr(from, line.find("\"", from) - from)


static func _remap(line: String, swaps: Dictionary) -> String:
	var marker := "ExtResource(\""
	var at := line.find(marker)
	while at >= 0:
		var from := at + marker.length()
		var id := line.substr(from, line.find("\"", from) - from)
		if swaps.has(id):
			line = line.substr(0, from) + str(swaps[id]) + line.substr(from + id.length())
			id = str(swaps[id])
		at = line.find(marker, from + id.length())
	return line


## Compares the built node with the one loaded from a scene file: class, name, children in order,
## the groups, and every stored property of either side, each difference added to `diffs`. A
## control's position and size are not read: the anchors and offsets they follow from are.
static func compare(built: Node, loaded: Node, path: String, root: Node, diffs: Array[String]) -> void:
	if built.get_class() != loaded.get_class():
		diffs.append("%s: class %s, file %s" % [path, built.get_class(), loaded.get_class()])
		return
	if built.name != loaded.name:
		diffs.append("%s: named %s, file %s" % [path, built.name, loaded.name])
	for prop_name in _stored_names(built, loaded):
		var why := _why(built.get(prop_name), loaded.get(prop_name), 0)
		if why != "":
			diffs.append("%s.%s: %s" % [path, prop_name, why])
	var groups_built := _groups(built)
	var groups_loaded := _groups(loaded)
	if groups_built != groups_loaded:
		diffs.append("%s: groups %s, file %s" % [path, str(groups_built), str(groups_loaded)])
	var kept: Array[Node] = []
	for child in built.get_children():
		if child.owner == root:
			kept.append(child)
	if kept.size() != loaded.get_child_count():
		var built_names: Array[String] = []
		for child in kept:
			built_names.append(String(child.name))
		var file_names: Array[String] = []
		for child in loaded.get_children():
			file_names.append(String(child.name))
		diffs.append("%s: %d children built and saved %s, %d in the file %s" % [path, kept.size(), str(built_names), loaded.get_child_count(), str(file_names)])
		return
	for i in kept.size():
		compare(kept[i], loaded.get_child(i), path + "/" + String(kept[i].name), root, diffs)


## Every property either node stores, once. A theme override or a metadata entry is listed as stored
## only on the node that sets it, so one list alone would not show it. Position and size are left out
## for a control alone: on any other node, or inside a resource, nothing else says what they are.
static func _stored_names(a: Object, b: Object) -> Array[String]:
	var names: Array[String] = []
	for node in [a, b]:
		for prop in node.get_property_list():
			var n: String = prop["name"]
			if n in ["owner", "scene_file_path"] or (node is Control and n in ["position", "size"]):
				continue
			if (prop["usage"] & PROPERTY_USAGE_STORAGE) and not n in names:
				names.append(n)
	return names


## The groups a node is in that the engine does not keep for itself, in a fixed order.
static func _groups(node: Node) -> Array[String]:
	var found: Array[String] = []
	for g in node.get_groups():
		if not String(g).begins_with("_"):
			found.append(String(g))
	found.sort()
	return found


static func _show(v: Variant) -> String:
	if v == null:
		return "not set"
	if v is Resource and v.resource_path != "" and not "::" in v.resource_path:
		return v.resource_path
	if v is String and "\n" in v:
		return "\"%s\"" % v.c_escape()
	return str(v)


## Why two values differ, or "" when they do not. For a value it is just that they differ, for a
## resource the first property of either that does, so a changed style is named by its field.
static func _why(a: Variant, b: Variant, depth: int) -> String:
	if a is Object and b is Object:
		if a.get_class() != b.get_class():
			return "class %s, file %s" % [a.get_class(), b.get_class()]
		if a is Resource and b is Resource:
			var own: String = a.resource_path
			var theirs: String = b.resource_path
			if own != "" and theirs != "" and not "::" in own and not "::" in theirs:
				return "" if own == theirs else "path %s, file %s" % [own, theirs]  # a file on disk is the same one or it is not
		if depth >= 3 or not (a is Resource):
			return ""
		for prop_name in _stored_names(a, b):
			var inner := _why(a.get(prop_name), b.get(prop_name), depth + 1)
			if inner != "":
				return "%s: %s" % [prop_name, inner]
		return ""
	if typeof(a) != typeof(b):
		return "%s, file %s" % [_show(a), _show(b)]
	var same := false
	if a is float:
		same = is_equal_approx(a, b)
	elif a is String:
		# A scene file checked out with CRLF line ends holds them inside a multi-line string.
		same = a.replace("\r\n", "\n") == b.replace("\r\n", "\n")
	elif a is Vector2 or a is Color or a is Rect2:
		same = a.is_equal_approx(b)
	else:
		same = a == b
	return "" if same else "%s, file %s" % [_show(a), _show(b)]
