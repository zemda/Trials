class_name AbilityCatalog
extends Resource

const PATH := "res://core/abilities/catalog.tres"

## the position in the list is the ability's bit in level and shrine flags
@export var defs: Array[AbilityDef] = []

static var _main: AbilityCatalog


static func main() -> AbilityCatalog:
	if _main == null:
		_main = load(PATH)
	return _main


static func find(id: StringName) -> AbilityDef:
	for def in main().defs:
		if def.id == id:
			return def
	return null


static func flag(id: StringName) -> int:
	for index in main().defs.size():
		if main().defs[index].id == id:
			return 1 << index
	return 0


static func def_of_flag(flag_value: int) -> AbilityDef:
	var defs := main().defs
	for index in defs.size():
		if flag_value == 1 << index:
			return defs[index]
	return null


## "dash, slam" as flags, -1 for an unknown name
static func flags_from(names: String) -> int:
	var flags := 0
	for word in names.split(",", false):
		var bit := flag(StringName(word.strip_edges().to_lower()))
		if bit == 0:
			return -1
		flags |= bit
	return flags


static func names() -> String:
	return ", ".join(main().defs.map(func(def: AbilityDef) -> String: return def.id))


## for @export_enum style hints: "Dash:1,Glide:2"
static func enum_hint() -> String:
	var parts: PackedStringArray = []
	for def in main().defs:
		parts.append("%s:%d" % [def.title, flag(def.id)])
	return ",".join(parts)
