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
## (one edited by hand after it was written) with the built screen and prints each difference. `--out` writes the scene (give a scratch path first and read it; a header uid
## the file did not already have is not added). `--verify` then loads the written file without
## entering the tree and compares it with the built screen, node by node, property by property.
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
	_keep_header_uid(out, original)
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
	_compare(root, again, root.name, root, diffs)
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


## The engine writes a uid into a scene it saves; a file that had none keeps none.
func _keep_header_uid(out: String, original: String) -> void:
	if original.split("\n")[0].contains("uid="):
		return
	var text := FileAccess.get_file_as_string(out)
	var head := text.split("\n")[0]
	var stripped := head.substr(0, head.find(" uid=\"")) + head.substr(head.find("\"", head.find(" uid=\"") + 6) + 1)
	if head.contains(" uid=\""):
		var file := FileAccess.open(out, FileAccess.WRITE)
		file.store_string(stripped + text.substr(head.length()))


## Compares the built node with the one loaded from the written file: class, children in order, and
## every stored property. A control's position and size are the container's to set, so are left out.
func _compare(built: Node, loaded: Node, path: String, root: Node, diffs: Array[String]) -> void:
	if built.get_class() != loaded.get_class():
		diffs.append("%s: class %s, file %s" % [path, built.get_class(), loaded.get_class()])
		return
	if built.name != loaded.name:
		diffs.append("%s: named %s, file %s" % [path, built.name, loaded.name])
	for prop in built.get_property_list():
		if not (prop["usage"] & PROPERTY_USAGE_STORAGE) or prop["name"] in ["position", "size", "owner", "scene_file_path"]:
			continue
		if not _same(built.get(prop["name"]), loaded.get(prop["name"]), 0):
			diffs.append("%s.%s: %s, file %s" % [path, prop["name"], str(built.get(prop["name"])), str(loaded.get(prop["name"]))])
	var kept: Array[Node] = []
	for child in built.get_children():
		if child.owner == root:
			kept.append(child)
	if kept.size() != loaded.get_child_count():
		diffs.append("%s: %d children built and saved, %d in the file" % [path, kept.size(), loaded.get_child_count()])
		return
	for i in kept.size():
		_compare(kept[i], loaded.get_child(i), path + "/" + String(kept[i].name), root, diffs)


func _same(a: Variant, b: Variant, depth: int) -> bool:
	if a is Object and b is Object:
		if a.get_class() != b.get_class():
			return false
		if depth >= 3 or not (a is Resource):
			return true
		for prop in a.get_property_list():
			if (prop["usage"] & PROPERTY_USAGE_STORAGE) and not _same(a.get(prop["name"]), b.get(prop["name"]), depth + 1):
				return false
		return true
	if typeof(a) != typeof(b):
		return false
	if a is float:
		return is_equal_approx(a, b)
	if a is Vector2 or a is Color or a is Rect2:
		return a.is_equal_approx(b)
	return a == b
