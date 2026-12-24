class_name SceneText
extends RefCounted
## A .tscn file as text in sections. What nobody sets is written back byte for byte.


class Section:
	var head := ""
	var body: PackedStringArray = []

	func kind() -> String:
		return head.substr(1).get_slice(" ", 0).trim_suffix("]")

	func attribute(name: String) -> String:
		var from := head.find(" %s=\"" % name)
		if from < 0:
			return ""
		from += name.length() + 3
		return head.substr(from, head.find("\"", from) - from)

	## path of a node below the scene's root, "." for the root itself
	func path() -> String:
		var parent := attribute("parent")
		if parent == "":
			return "."
		return attribute("name") if parent == "." else parent.path_join(attribute("name"))

	func has(property: String) -> bool:
		return _line_of(property) >= 0

	func properties() -> PackedStringArray:
		var names: PackedStringArray = []
		for line in body:
			var name := SceneText.property_in(line)
			if name != "":
				names.append(name)
		return names

	## `order` lists the node's properties the way the engine writes them
	func put(property: String, value: Variant, order: Array) -> void:
		var line := "%s = %s" % [property, var_to_str(value)]
		if value is PackedByteArray:
			line = "%s = PackedByteArray(\"%s\")" % [property, Marshalls.raw_to_base64(value)]
		var at := _line_of(property)
		if at >= 0:
			var end := at + 1
			while end < body.size() and body[end] != "" and SceneText.property_in(body[end]) == "":
				end += 1
			body = body.slice(0, at) + PackedStringArray([line]) + body.slice(end)
			return
		at = 0
		for i in body.size():
			var name := SceneText.property_in(body[i])
			if name != "" and order.find(name) <= order.find(property):
				at = i + 1
				while at < body.size() and body[at] != "" and SceneText.property_in(body[at]) == "":
					at += 1
		body.insert(at, line)

	func _line_of(property: String) -> int:
		for i in body.size():
			if SceneText.property_in(body[i]) == property:
				return i
		return -1


static var _starts := RegEx.create_from_string("^\\[(gd_scene|ext_resource|sub_resource|node|connection|editable)[ \\]]")
static var _property := RegEx.create_from_string("^([A-Za-z_][\\w/]*) = ")

var sections: Array[Section] = []


static func parse(text: String) -> SceneText:
	var scene := SceneText.new()
	for line in text.split("\n"):
		if _starts.search(line) != null:
			var section := Section.new()
			section.head = line
			scene.sections.append(section)
		else:
			scene.sections[-1].body.append(line)
	return scene


static func property_in(line: String) -> String:
	var found := _property.search(line)
	return found.get_string(1) if found != null else ""


func text() -> String:
	var lines: PackedStringArray = []
	for section in sections:
		lines.append(section.head)
		lines.append_array(section.body)
	return "\n".join(lines)


func of_kind(kind: String) -> Array[Section]:
	return sections.filter(func(section: Section) -> bool: return section.kind() == kind)


func node(path: String) -> Section:
	for section in of_kind("node"):
		if section.path() == path:
			return section
	return null


func remove_node(path: String) -> void:
	sections = sections.filter(func(section: Section) -> bool:
		return section.kind() != "node" or not _is_in(section.path(), path))


## behind everything that hangs on the node at `path`, "." is the end of the tree
func add_node(section: Section, path: String) -> void:
	var at := -1
	for i in sections.size():
		if sections[i].kind() == "node" and (path == "." or _is_in(sections[i].path(), path)):
			at = i
	_insert(section, at, true)


func add_editable(section: Section) -> void:
	_insert(section, sections.size() - 1, sections[-1].kind() != "editable")


## takes over the ext and sub resources of another scene and returns its nodes with the ids they have here
func adopt(other: SceneText, tag: String) -> Array[Section]:
	var external := {}
	for section in of_kind("ext_resource"):
		external[section.attribute("path")] = section.attribute("id")
	var ids := {}
	for section in other.of_kind("ext_resource"):
		var path := section.attribute("path")
		var id := section.attribute("id")
		if not external.has(path):
			external[path] = "%s_%d" % [tag, external.size() + 1]
			section.head = section.head.replace("id=\"%s\"" % id, "id=\"%s\"" % external[path])
			_insert(section, _last("ext_resource"), false)
		ids["ExtResource(\"%s\")" % id] = "ExtResource(\"%s\")" % external[path]
	var number := of_kind("sub_resource").size()
	var used := other.of_kind("sub_resource")
	for section in used:
		var id := section.attribute("id")
		number += 1
		var name := "%s_%s_%d" % [section.attribute("type"), tag, number]
		section.head = section.head.replace("id=\"%s\"" % id, "id=\"%s\"" % name)
		ids["SubResource(\"%s\")" % id] = "SubResource(\"%s\")" % name
	for section in used:
		_rename(section, ids)
		var last := _last("sub_resource")
		_insert(section, last if last >= 0 else _last("ext_resource"), true)
	var nodes := other.of_kind("node")
	for section in nodes:
		_rename(section, ids)
	_count_resources()
	return nodes


static func _is_in(path: String, parent: String) -> bool:
	return path == parent or path.begins_with(parent + "/")


static func _rename(section: Section, ids: Dictionary) -> void:
	var known := RegEx.create_from_string("(Ext|Sub)Resource\\(\"[^\"]+\"\\)")
	var lines := PackedStringArray([section.head]) + section.body
	for i in lines.size():
		var renamed := ""
		var from := 0
		for found in known.search_all(lines[i]):
			renamed += lines[i].substr(from, found.get_start() - from) + ids.get(found.get_string(), found.get_string())
			from = found.get_end()
		lines[i] = renamed + lines[i].substr(from)
	section.head = lines[0]
	section.body = lines.slice(1)


func _last(kind: String) -> int:
	return sections.rfind_custom(func(section: Section) -> bool: return section.kind() == kind)


# blank lines stand between sections, the last one ends the file with a single line break
func _insert(section: Section, after: int, apart: bool) -> void:
	while not section.body.is_empty() and section.body[-1] == "":
		section.body.remove_at(section.body.size() - 1)
	var before := sections[after].body
	var tail := before.size()
	while tail > 0 and before[tail - 1] == "":
		tail -= 1
	section.body.append_array(before.slice(tail))
	sections[after].body = before.slice(0, tail)
	if apart:
		sections[after].body.append("")
	sections.insert(after + 1, section)


func _count_resources() -> void:
	var steps := RegEx.create_from_string("load_steps=\\d+")
	var count := of_kind("ext_resource").size() + of_kind("sub_resource").size() + 1
	sections[0].head = steps.sub(sections[0].head, "load_steps=%d" % count)
