class_name LevelBuilder
extends RefCounted
## Builds a level scene from a text description with the node layout of the hand-made levels. Command line: tests/tools/build_level.tscn.
##
## A piece for a finished level is the same text without S, F and ~, see LevelRecipe. There a blank leaves a cell as it is, '.' and objects empty it.
##
## Header, one `key: value` per line; lines starting with ';' and blank lines outside the map are ignored:
##   name: Level 05              level name (required), also names the root node
##   origin: -5,-24              cell of the map's top-left character; a cell is 16x16 px
##   respawn_height: 300         optional, default: map bottom + 200 px
##   camera.left/.right/.top/.bottom: 0   optional px, default: the map's edges
##   abilities: dash, glide      optional, what the player starts the level with (names from core/abilities/catalog.tres)
##   background.<property>: value         optional override on the Background node
##   background.map_theme: res://levels/background/themes/night.tres   the map setting, zone_theme too
##   depth: res://levels/level07/level07_depth.tscn   optional, replaces the depth dressing of the map setting, added as 'Depth'
##   turn: x,y,w,h;x,y,w,h       optional, parts of the map in world cells that can turn over, closed by rock all around.
##                               They are written again upside down below the map; a C or F right under a ceiling belongs
##                               to the copy. Only spikes, saws, exits, hook points and scene= pieces can stand in them
##   frame: x,y,w,h;x,y,w,h      optional, what the camera shows of them, default: each part
##   quarter: x,y,w,h>x,y;...    optional, the first rectangle is written again at the second cell with its right side
##                               down, a nerve in a wall of it leads there
##   map:                        ASCII rows, one character per cell, up to 'objects:' or the end
##   objects:
##   @x,y key=value key=value    parameters for the object at WORLD cell x,y
##
## Map characters:
##   ' ' or '.' empty    # solid tile
##   ^  spikes: a straight line of at least 4 cells touching solid on one side; every 4 cells become
##      one spikes.tscn and need 4 free cells above the floor (the sprite is 64 px tall)
##   S  player start (exactly one)    C  checkpoint    F  level end (at least one, or a threshold among the objects)
##   H  hook point (a run of H is one hook, x_scale = run length)
##   d  destructible platform and m  moving platform (run length = platform_length; m needs path=)
##   R  rope, c chain, w seesaw: hang down from the cell's top edge centre
##   B  cracked block (broken by enemies only)    J  spring standing on the cell's bottom edge, pad up
##   L  lurker, A  assassin, P  spitter, W  wisp
##   T  teleport entrance (needs happy=<digit> sad=<digit>), 1-9 teleport destinations
##   v  stalactite hanging from the cell's top edge centre (the cell above must be solid)
##   K  crusher; the cell is the top-left of its size (default 2x2 tiles), which must be free of tiles
##   O  pendulum pivoting at the cell's top edge centre
##   *  rail saw starting at the cell centre (path= like m; a single cell is a blade standing still)
##   X  spider at the cell centre; it walks the nearest tile surface within 24 px (thread=ambush|yoyo|abseil|swing)
##   D  hound standing on the cell's bottom edge (preset=hound|runner|leaper, default hound)
##   M  ram standing on the cell's bottom edge
##   ~  the tide (at most one): its surface starts at the cell's top edge, the column does not matter
##   g  tide gate centred in the cell (size= in px, mode=0 sets the speed, 1 pauses)
##   %  wind zone; the cell is the top-left of its size (size=Vector2i(w,h) in tiles, direction=, strength=, pattern=0|1|2)
##   p  pressure plate standing on the cell's bottom edge    t  target centred in the cell
##   G  gate and b bridge, growing from the cell's top-left corner (tiles=, direction=); all four take channel=name
##   y  phase block of group A and z of group B; touching cells of one group merge into rectangles. Only one
##      group is solid at a time and they swap per the header keys phase.mode (0 every jump, 1 beat, 2 manual),
##      phase.beat and phase.warn (ticks), phase.start (0 or 1, the solid group at the start), phase.active
##   E  echo shrine and  e  echo ward, standing on the cell's bottom edge (delay=, count=, spacing=, tag=, ...)
##   =  rail hook: a hook point on a carriage that rides a rail from the cell centre (path= and loop= like *;
##      mode=1 waits and runs only while hooked; channel= runs it only while that switch channel is on)
##   x  hook crate, a 2x2 block whose bottom-left is the cell; a shot from the ground reels it in
##   a  ability shrine standing in the cell (ability=<name in the ability catalog>)    o  dash crystal centred in the cell
##   l  lantern, u  lumen block (merges like y), k  cog, n  moth swarm, Q  quiller, V  vent, Y  gravity well,
##      U  shade, N  null shroud (size= zone like %); l, Q, V and U stand on the cell's bottom edge
##
## A piece without a map character is placed on an empty cell by an object line naming its scene:
##   @x,y scene=res://....tscn [anchor=centre|bottom|area|side] key=value
## It is added to 'Objects', in the cell's centre by default, anchors as in ANCHORS. On a side it grows out of the
## solid tile next to the cell, its own up points into the tile.
##
## Objects: a run (H, d, m) is addressed by its LEFT cell. Every key=value must be an exported property
## of the object's scene, plus rotation and scale; values use Godot syntax (3, 0.4, true, Color(1,0,0,1), "text").
## Extra keys: chain solid=true; T happy=, sad=; m, * and = path=x,y;x,y;... (world cells after the start cell),
## loop=true closes the polyline. The rope takes position and segment_count only.
## D preset=; ~ start_row=<cell y> and stop_row=<cell y> set start_height and stop_height to that row's top edge.
## StringName properties such as the hound's pack take a bare word (pack=alpha).
## A spring with rotation=<radians> tilts about its base and keeps the base on the cell's bottom edge centre.

const TILE := LevelCells.TILE
const LEVEL_SCRIPT := "res://core/level_manager/level_manager.gd"
const DONE_SCENE := "res://levels/level_done_area/LevelDoneArea.tscn"
const TILE_MAP_SCENE := "res://levels/level_tile_map.tscn"
const SOLID_SEGMENT_DATA := "res://resources/segment/SolidSegmentData.tres"
const VALID_CHARS := "#^SCFHRcwdmLAPWT123456789BJvKO*XD~g%ptGbyzMEe=xaolunkQVYUN"

const KINDS := {
	"H": ["res://nodes/environment/world/hook_point/HookPoint.tscn", "HookPoints", "HookPoint"],
	"w": ["res://nodes/environment/world/seesaw/Seesaw.tscn", "SeeSaws", "Seesaw"],
	"c": ["res://nodes/environment/world/chain/Chain.tscn", "NotsolidChains", "Chain"],
	"R": ["res://nodes/environment/world/rope/Rope.tscn", "Ropes", "Rope"],
	"L": ["res://nodes/enemy/lurker/lurker.tscn", "Enemies", "Lurker"],
	"A": ["res://nodes/enemy/assassin/Assassin.tscn", "Enemies", "Assassin"],
	"P": ["res://nodes/enemy/spitter/Spitter.tscn", "Enemies", "Spitter"],
	"W": ["res://nodes/enemy/wisp/Wisp.tscn", "Enemies", "Wisp"],
	"^": ["res://nodes/environment/traps/spikes.tscn", "Spikes", "Spikes"],
	"C": ["res://levels/checkpoint/Checkpoint.tscn", "Checkpoints", "Checkpoint"],
	"T": ["res://levels/teleport_area/TeleportArea.tscn", "Teleports", "TeleportArea"],
	"d": ["res://nodes/environment/world/destructible_platform/DestructiblePlatform.tscn", "Platforms", "DestructiblePlatform"],
	"m": ["res://nodes/environment/world/moving_platform/MovingPlatform.tscn", "Platforms", "MovingPlatform"],
	"B": ["res://nodes/environment/world/cracked_block/CrackedBlock.tscn", "Blocks", "CrackedBlock"],
	"J": ["res://nodes/environment/world/spring/Spring.tscn", "Springs", "Spring"],
	"v": ["res://nodes/environment/traps/stalactite/stalactite.tscn", "Traps", "Stalactite"],
	"K": ["res://nodes/environment/traps/crusher/crusher.tscn", "Traps", "Crusher"],
	"O": ["res://nodes/environment/traps/pendulum/pendulum.tscn", "Traps", "Pendulum"],
	"*": ["res://nodes/environment/traps/rail_saw/rail_saw.tscn", "Traps", "RailSaw"],
	"X": ["res://nodes/enemy/spider/Spider.tscn", "Enemies", "Spider"],
	"D": ["res://nodes/enemy/hound/Hound.tscn", "Enemies", "Hound"],
	"M": ["res://nodes/enemy/ram/Ram.tscn", "Enemies", "Ram"],
	"~": ["res://nodes/environment/hazards/tide/Tide.tscn", "", "Tide"],
	"g": ["res://nodes/environment/hazards/tide/TideGate.tscn", "TideGates", "TideGate"],
	"%": ["res://nodes/environment/world/wind/wind_zone.tscn", "", "WindZone"],
	"p": ["res://nodes/environment/world/switch/SwitchPlate.tscn", "Switches", "SwitchPlate"],
	"t": ["res://nodes/environment/world/switch/SwitchTarget.tscn", "Switches", "SwitchTarget"],
	"G": ["res://nodes/environment/world/switch/SwitchGate.tscn", "Switches", "SwitchGate"],
	"b": ["res://nodes/environment/world/switch/SwitchBridge.tscn", "Switches", "SwitchBridge"],
	"E": ["res://nodes/enemy/echo/EchoShrine.tscn", "", "EchoShrine"],
	"e": ["res://nodes/enemy/echo/EchoWard.tscn", "", "EchoWard"],
	"=": ["res://nodes/environment/world/rail_hook/RailHook.tscn", "HookPoints", "RailHook"],
	"x": ["res://nodes/environment/world/hook_crate/HookCrate.tscn", "Crates", "HookCrate"],
	"a": ["res://nodes/environment/world/ability_shrine/AbilityShrine.tscn", "", "AbilityShrine"],
	"o": ["res://nodes/environment/world/dash_crystal/DashCrystal.tscn", "", "DashCrystal"],
	"l": ["res://nodes/environment/world/lantern/lantern.tscn", "Lights", "Lantern"],
	"n": ["res://nodes/enemy/moth_swarm/moth_swarm.tscn", "Enemies", "MothSwarm"],
	"k": ["res://nodes/environment/world/cog/cog.tscn", "Cogs", "Cog"],
	"Q": ["res://nodes/enemy/quiller/quiller.tscn", "Enemies", "Quiller"],
	"V": ["res://nodes/environment/traps/vent/vent.tscn", "Traps", "Vent"],
	"Y": ["res://nodes/environment/world/gravity_well/gravity_well.tscn", "", "GravityWell"],
	"U": ["res://nodes/enemy/shade/shade.tscn", "Enemies", "Shade"],
	"N": ["res://nodes/environment/world/null_shroud/null_shroud.tscn", "", "NullShroud"],
}
## where an object stands in its cell: "bottom" is the bottom edge centre, "area" a zone whose size= tiles start at the cell's top-left, centre when missing
const ANCHORS := {"l": "bottom", "Q": "bottom", "V": "bottom", "U": "bottom", "J": "bottom", "p": "bottom",
		"M": "bottom", "E": "bottom", "e": "bottom", "N": "area"}
## the char of the pieces placed by scene=, never on the map
const SCENE_CHAR := "@"
const OTHER_ENDS: Array[String] = ["res://levels/threshold/threshold.tscn"]
const SCENE_CONTAINER := "Objects"
## the char of the blocks that follow a binding other than the phase controller
const LUMEN_CHAR := "u"
const PHASE_BLOCKS := "yz" + LUMEN_CHAR
const LIGHT_BINDING := "res://nodes/environment/world/lumen_block/light_binding.gd"
const HOUND_PRESETS := {
	"hound": ["res://nodes/enemy/hound/Hound.tscn", "Hound"],
	"runner": ["res://nodes/enemy/hound/HoundRunner.tscn", "HoundRunner"],
	"leaper": ["res://nodes/enemy/hound/HoundLeaper.tscn", "HoundLeaper"],
}
const HOUND_RADIUS := 7.0
const CONTAINERS: Array[String] = ["HookPoints", "SeeSaws", "SolidChains", "NotsolidChains", "Ropes",
		"Enemies", "Spikes", "Checkpoints", "Teleports", "Platforms", "Blocks", "Springs", "Traps", "TideGates", "Switches", "Crates",
		"Lights", "Cogs", SCENE_CONTAINER]
## containers that exist only when a level has one of these chars
const OPTIONAL_CONTAINERS := {"Switches": "ptGb", "Crates": "x", "Lights": "l", "Cogs": "k", SCENE_CONTAINER: SCENE_CHAR}
const COMMON_PROPERTIES := ["rotation", "scale"]
const NEEDS_HEADROOM := "SCAPM"
const PHASE_KEYS := {"phase.beat": "beat_ticks", "phase.warn": "warn_ticks", "phase.start": "start_group"}
const SPIKE_CHUNK := 4
## sprite centre relative to the spikes.tscn origin (measured: 64 px sprite, origin at its bottom-left + (16,-16))
const SPIKE_CENTRE_OFFSET := Vector2(16, -16)

var errors: PackedStringArray = []

var _header := {}
var _origin := Vector2i.ZERO
var _grid := {}
var _map_size := Vector2i.ZERO
var _map_line := 0
var _objects := {}
var _entities: Array[Dictionary] = []
var _halls: LevelHalls
var _counters := {}
## for a piece: the rock around it, the cells it empties and the names that are in use
var _ground := {}
var _cleared: Array[Vector2i] = []
var _taken := {}


static func build(text: String, script_path: String = "") -> Dictionary:
	var builder := LevelBuilder.new()
	var scene := builder._run(text, script_path)
	return {"scene": scene, "errors": builder.errors}


## {"root", "solid", "cleared", "area", "errors"}, the root holds the containers of a level with the piece's objects at their world positions
static func build_piece(text: String, ground: Dictionary, taken: Dictionary) -> Dictionary:
	var builder := LevelBuilder.new()
	builder._ground = ground
	builder._taken = taken
	builder._header["name"] = ["Piece", 0]
	builder._parse(text)
	builder._check_piece()
	if builder.errors.is_empty():
		builder._collect_entities()
		builder._attach_object_lines()
	var root := Node2D.new()
	root.name = "Piece"
	if builder.errors.is_empty():
		builder._place_things(root, null)
	return {"root": root, "solid": builder._cells_of("#"), "cleared": builder._cleared,
			"area": Rect2i(builder._origin, builder._map_size), "errors": builder.errors}


func _run(text: String, script_path: String) -> PackedScene:
	_parse(text)
	_halls = LevelHalls.from_header(_header)
	if not _halls.is_empty():
		_halls.prepare(_grid, _origin.y + _map_size.y)
	errors.append_array(_halls.errors)
	if not errors.is_empty():
		return null
	_check_map()
	_collect_entities()
	_attach_object_lines()
	if not errors.is_empty():
		return null
	var root := _construct(script_path)
	if not errors.is_empty():
		root.free()
		return null
	var packed := PackedScene.new()
	var result := packed.pack(root)
	root.free()
	if result != OK:
		errors.append("could not pack the scene (error %d)" % result)
		return null
	return packed


func _err(line: int, message: String) -> void:
	errors.append("line %d: %s" % [line, message])


func _cell_err(cell: Vector2i, message: String) -> void:
	var line := _map_line + (cell.y - _origin.y)
	errors.append("line %d, cell (%d,%d): %s" % [line, cell.x, cell.y, message])


func _parse_cell(text: String, line: int) -> Variant:
	var parts := text.strip_edges().split(",")
	if parts.size() != 2 or not parts[0].strip_edges().is_valid_int() or not parts[1].strip_edges().is_valid_int():
		_err(line, "expected a cell as 'x,y', got '%s'" % text)
		return null
	return Vector2i(parts[0].strip_edges().to_int(), parts[1].strip_edges().to_int())


func _parse(text: String) -> void:
	var section := "header"
	var rows: Array[String] = []
	var lines := text.split("\n")
	for i in lines.size():
		var raw := lines[i].trim_suffix("\r")
		var line := i + 1
		var stripped := raw.strip_edges()
		if section == "map":
			if stripped == "objects:":
				section = "objects"
			else:
				rows.append(raw)
			continue
		if stripped.is_empty() or stripped.begins_with(";"):
			continue
		if section == "objects":
			_parse_object_line(stripped, line)
			continue
		if stripped == "map:":
			section = "map"
			_map_line = line + 1
			continue
		if stripped == "objects:":
			section = "objects"
			continue
		var colon := stripped.find(":")
		if colon < 1:
			_err(line, "expected 'key: value', got '%s'" % stripped)
			continue
		_header[stripped.substr(0, colon).strip_edges().to_lower()] = [stripped.substr(colon + 1).strip_edges(), line]

	if not _header.has("name"):
		errors.append("missing header 'name:'")
	if section == "header" or rows.is_empty():
		errors.append("missing 'map:' section")
	if _header.has("origin"):
		var origin: Variant = _parse_cell(_header["origin"][0], _header["origin"][1])
		if origin != null:
			_origin = origin
	while not rows.is_empty() and rows[-1].strip_edges().is_empty():
		rows.pop_back()
	_read_map(rows)


func _read_map(rows: Array[String]) -> void:
	_map_size.y = rows.size()
	for y in rows.size():
		_map_size.x = maxi(_map_size.x, rows[y].length())
		for x in rows[y].length():
			var ch := rows[y][x]
			var cell := _origin + Vector2i(x, y)
			if ch != " " and ch != "#":
				_cleared.append(cell)
			if ch == " " or ch == ".":
				continue
			if ch == "\t" or VALID_CHARS.find(ch) == -1:
				_cell_err(cell, "unknown map character '%s'" % ch)
				continue
			_grid[cell] = ch


func _parse_object_line(stripped: String, line: int) -> void:
	if not stripped.begins_with("@"):
		_err(line, "object lines start with '@x,y', got '%s'" % stripped)
		return
	var tokens := stripped.substr(1).split(" ", false)
	var cell: Variant = _parse_cell(tokens[0], line)
	if cell == null:
		return
	if _objects.has(cell):
		_err(line, "cell (%d,%d) already has an object line (line %d)" % [cell.x, cell.y, _objects[cell]["line"]])
		return
	var params := {}
	for t in range(1, tokens.size()):
		var eq := tokens[t].find("=")
		if eq < 1:
			_err(line, "expected key=value, got '%s'" % tokens[t])
			return
		params[tokens[t].substr(0, eq)] = tokens[t].substr(eq + 1)
	_objects[cell] = {"params": params, "line": line, "used": false}


func _is_solid(cell: Vector2i) -> bool:
	return _grid.get(cell, "") == "#" or (_ground.has(cell) and not _cleared.has(cell))


func _cells_of(ch: String) -> Array[Vector2i]:
	return _sorted_cells().filter(func(cell: Vector2i) -> bool: return _grid[cell] == ch)


func _check_piece() -> void:
	if not _header.has("origin"):
		errors.append("a piece needs 'origin:'")
	for key: String in _header:
		if not key in ["name", "origin"] and not key.begins_with("phase."):
			_err(_header[key][1], "'%s' belongs to a whole level, not to a piece" % key)
		elif key.begins_with("phase.") and _taken.has("PhaseController"):
			_err(_header[key][1], "'%s' is set already, the phase blocks run on the clock the level has" % key)
	for cell: Vector2i in _grid:
		if "SF~".contains(_grid[cell]):
			_cell_err(cell, "'%s' belongs to a whole level, not to a piece" % _grid[cell])
	_check_room()


func _check_map() -> void:
	var starts: Array[Vector2i] = []
	var ends := 0
	for cell: Vector2i in _grid:
		match _grid[cell]:
			"S": starts.append(cell)
			"F": ends += 1
	if starts.is_empty():
		errors.append("the map has no player start 'S'")
	elif starts.size() > 1:
		_cell_err(starts[1], "second player start 'S' (first at (%d,%d))" % [starts[0].x, starts[0].y])
	if ends == 0 and not _objects.values().any(func(object: Dictionary) -> bool: return object["params"].get("scene") in OTHER_ENDS):
		errors.append("the map has no level end 'F'")
	var tides := _cells_of("~")
	if tides.size() > 1:
		_cell_err(tides[1], "second tide '~' (a level has at most one)")
	_check_room()


func _check_room() -> void:
	for cell: Vector2i in _grid:
		if NEEDS_HEADROOM.contains(_grid[cell]) and _is_solid(cell + Vector2i.UP):
			_cell_err(cell, "object '%s' is inside solid tiles (the cell above it is solid)" % _grid[cell])
		if _grid[cell] == "M" and _is_solid(cell + Vector2i(0, -2)):
			_cell_err(cell, "a ram is 40 px tall and needs the two cells above it free")
		if _grid[cell] == "v" and not _is_solid(cell + Vector2i.UP):
			_cell_err(cell, "a stalactite needs a solid tile above it to hang from")


func _sorted_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	cells.assign(_grid.keys())
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	return cells


func _collect_entities() -> void:
	var spikes: Array[Vector2i] = []
	for cell in _sorted_cells():
		var ch: String = _grid[cell]
		if ch == "#" or ch.is_valid_int() or PHASE_BLOCKS.contains(ch):
			continue
		if ch == "^":
			spikes.append(cell)
		elif "Hdm".contains(ch):
			if _grid.get(cell + Vector2i.LEFT, "") == ch:
				continue
			var length := 1
			while _grid.get(cell + Vector2i(length, 0), "") == ch:
				length += 1
			_entities.append({"char": ch, "cell": cell, "length": length})
		else:
			_entities.append({"char": ch, "cell": cell, "length": 1})
	_collect_spikes(spikes)


func _collect_spikes(cells: Array[Vector2i]) -> void:
	var seen := {}
	for start in cells:
		if seen.has(start):
			continue
		var group: Array[Vector2i] = [start]
		seen[start] = true
		var i := 0
		while i < group.size():
			for dir in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
				var next: Vector2i = group[i] + dir
				if _grid.get(next, "") == "^" and not seen.has(next):
					seen[next] = true
					group.append(next)
			i += 1
		_add_spike_line(group)


func _add_spike_line(group: Array[Vector2i]) -> void:
	var first := group[0]
	for cell in group:
		if cell.y < first.y or (cell.y == first.y and cell.x < first.x):
			first = cell
	var horizontal := group.all(func(c: Vector2i) -> bool: return c.y == first.y)
	var vertical := group.all(func(c: Vector2i) -> bool: return c.x == first.x)
	if group.size() < SPIKE_CHUNK:
		_cell_err(first, "spikes need a straight run of at least %d cells, this one has %d" % [SPIKE_CHUNK, group.size()])
		return
	if not horizontal and not vertical:
		_cell_err(first, "spikes must form one straight horizontal or vertical line")
		return
	var step := Vector2i.RIGHT if horizontal else Vector2i.DOWN
	var directions: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT]
	if horizontal:
		directions = [Vector2i.DOWN, Vector2i.UP]
	var facing := Vector2i.ZERO
	for candidate in directions:
		if group.all(func(c: Vector2i) -> bool: return _is_solid(c + candidate)):
			facing = candidate
			break
	if facing == Vector2i.ZERO:
		_cell_err(first, "spikes must touch solid tiles along their whole length (below, above, left or right)")
		return
	var count := group.size()
	for k in ceili(count / float(SPIKE_CHUNK)):
		var offset := mini(k * SPIKE_CHUNK, count - SPIKE_CHUNK)
		_entities.append({"char": "^", "cell": first + step * offset, "length": SPIKE_CHUNK,
				"solid_side": facing, "horizontal": horizontal, "run_start": first, "run_cells": count})


func _attach_object_lines() -> void:
	var by_cell := {}
	for entity in _entities:
		if entity["char"] != "^":
			by_cell[entity["cell"]] = entity
	for cell: Vector2i in _objects:
		var info: Dictionary = _objects[cell]
		if info["params"].has("scene"):
			if _grid.has(cell):
				_err(info["line"], "a scene= line needs an empty cell, (%d,%d) holds '%s'" % [cell.x, cell.y, _grid[cell]])
				continue
			_entities.append({"char": SCENE_CHAR, "cell": cell, "length": 1, "line": info["line"], "params": info["params"]})
			continue
		if not by_cell.has(cell):
			var found: String = _grid.get(cell, "")
			var why := "the cell is empty" if found == "" else "'%s' is not an object (runs are addressed by their left cell)" % found
			if found == "#":
				why = "the cell is a solid tile"
			elif found == "^":
				why = "spikes take no parameters"
			_err(info["line"], "no object at cell (%d,%d): %s" % [cell.x, cell.y, why])
			continue
		by_cell[cell]["line"] = info["line"]
		by_cell[cell]["params"] = info["params"]


func _construct(script_path: String) -> Node2D:
	var root := Node2D.new()
	root.set_script(load(script_path if script_path != "" else LEVEL_SCRIPT))
	root.add_to_group("gameplay_level", true)

	var bounds := Rect2(Vector2(_origin * TILE), Vector2(_map_size * TILE))
	_apply_abilities(root)
	_apply_header(root, bounds)

	var timer := CanvasLayer.new()
	timer.name = "Timer"
	timer.layer = 0
	_add(root, timer, root)
	_add(timer, load("res://ui/timer/TimerUI.tscn").instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE), root, "TimerUi")

	var background: Control = load("res://levels/background/background.tscn").instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	_add(root, background, root, "Background")
	background.z_index = -5
	background.offset_left = bounds.position.x - 800
	background.offset_top = bounds.position.y - 600
	background.offset_right = bounds.end.x + 800
	background.offset_bottom = bounds.end.y + 600
	for key: String in _header:
		if key.begins_with("background."):
			var property := key.trim_prefix("background.")
			var text: String = _header[key][0]
			_set_param(background, property, text, _header[key][1], ["offset_left", "offset_top", "offset_right", "offset_bottom"])

	_add(root, load("res://ui/debug/DebugUI.tscn").instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE), root, "DebugUi")

	var start := Marker2D.new()
	_add(root, start, root, "PlayerStartPoint")

	var pathfinder := Node2D.new()
	pathfinder.set_script(load("res://core/pathfinder/pathfinder_manager.gd"))
	pathfinder.add_to_group("pathfinder_manager", true)
	_add(root, pathfinder, root, "Pathfinder")

	var map := Node.new()
	_add(root, map, root, "Map")
	var base: TileMapLayer = load(TILE_MAP_SCENE).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	_add(map, base, root, "base")
	base.add_to_group("Wrappable", true)
	base.set_cells_terrain_connect(_cells_of("#"), 0, 0)
	pathfinder.set("tile_map", base)
	if _header.has("depth"):
		_add(root, load(_header["depth"][0]).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE), root, "Depth")

	_place_things(root, start)
	root.set("player_start_point", start)
	if not _halls.is_empty():
		_halls.errors.clear()
		_halls.write(root, base, _camera_rect(root))
		errors.append_array(_halls.errors)
	return root


func _place_things(root: Node2D, start: Marker2D) -> void:
	var containers := {}
	for container_name in CONTAINERS:
		if OPTIONAL_CONTAINERS.has(container_name) and not _entities.any(func(e: Dictionary) -> bool: return OPTIONAL_CONTAINERS[container_name].contains(e["char"])):
			continue
		var container := Node.new()
		_add(root, container, root, container_name)
		containers[container_name] = container

	_place_phase_blocks(root)

	for entity in _entities:
		var ch: String = entity["char"]
		var cell: Vector2i = entity["cell"]
		if ch == "S":
			start.position = _centre(cell)
		elif ch == "F":
			var done: Area2D = load(DONE_SCENE).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
			_add(root, done, root, "LevelDoneArea")
			done.position = _centre(cell)
			_style_exit(done)
			_apply_params(done, entity, [])
		elif ch == "^":
			_place_spikes(root, containers["Spikes"], entity)
		elif ch == SCENE_CHAR:
			_place_scene(root, containers[SCENE_CONTAINER], entity)
		else:
			_place_object(root, containers, entity)


func _camera_rect(root: Node2D) -> Rect2:
	var corner := Vector2(root.get("camera_limit_left"), root.get("camera_limit_top"))
	return Rect2(corner, Vector2(root.get("camera_limit_right"), root.get("camera_limit_bottom")) - corner)


func _apply_header(root: Node2D, bounds: Rect2) -> void:
	var allowed := ["name", "origin", "respawn_height", "camera.left", "camera.right", "camera.top", "camera.bottom", "depth", "turn", "frame", "quarter"]
	for key: String in _header:
		if not allowed.has(key) and not key.begins_with("background.") and not key.begins_with("phase."):
			_err(_header[key][1], "unknown header key '%s'" % key)
	var level_name: String = _header["name"][0]
	root.name = level_name.replace(" ", "")
	root.set("level_name", level_name)
	root.set("camera_limit_left", _number("camera.left", bounds.position.x))
	root.set("camera_limit_right", _number("camera.right", bounds.end.x))
	root.set("camera_limit_top", _number("camera.top", bounds.position.y))
	root.set("camera_limit_bottom", _number("camera.bottom", bounds.end.y))
	root.set("respawn_height", _number("respawn_height", bounds.end.y + 200.0))


func _place_phase_blocks(root: Node) -> void:
	var rects: Array[Dictionary] = []
	for cell in _sorted_cells():
		var ch: String = _grid[cell]
		if not PHASE_BLOCKS.contains(ch) or _grid.get(cell + Vector2i.LEFT, "") == ch:
			continue
		var length := 1
		while _grid.get(cell + Vector2i(length, 0), "") == ch:
			length += 1
		var merged := false
		for rect in rects:
			if rect["char"] == ch and rect["cell"].x == cell.x and rect["size"].x == length and rect["cell"].y + rect["size"].y == cell.y:
				rect["size"].y += 1
				merged = true
				break
		if not merged:
			rects.append({"char": ch, "cell": cell, "size": Vector2i(length, 1)})
	if rects.is_empty():
		return
	var container := Node.new()
	_add(root, container, root, "PhaseBlocks")
	if rects.any(func(rect: Dictionary) -> bool: return rect["char"] != LUMEN_CHAR):
		var controller := PhaseController.new()
		_add(root, controller, root, "PhaseController")
		for key: String in _header:
			if key.begins_with("phase."):
				_set_param(controller, PHASE_KEYS.get(key, key.trim_prefix("phase.")), _header[key][0], _header[key][1], [])
	for rect in rects:
		var block := PhaseBlock.new()
		var cell: Vector2i = rect["cell"]
		var size: Vector2i = rect["size"]
		block.group = 1 if rect["char"] == "z" else 0
		if rect["char"] == LUMEN_CHAR:
			block.binding_script = load(LIGHT_BINDING)
		block.cells = size
		_add(container, block, root, _unique_name("PhaseBlock"))
		block.position = Vector2(cell * TILE) + Vector2(size * TILE) / 2.0


# read before the header check, which would call the key unknown
func _apply_abilities(root: Node2D) -> void:
	if not _header.has("abilities"):
		return
	var entry: Array = _header["abilities"]
	_header.erase("abilities")
	var flags := AbilityCatalog.flags_from(entry[0])
	if flags < 0:
		_err(entry[1], "'abilities' takes %s separated by commas, got '%s'" % [AbilityCatalog.names(), entry[0]])
		return
	root.set("abilities", flags)


func _place_shrine(node: Node2D, params: Dictionary, line: int) -> void:
	var flags := AbilityCatalog.flags_from(str(params.get("ability", "dash")))
	if AbilityCatalog.def_of_flag(flags) == null:
		_err(line, "a shrine grants one ability (ability=%s), got '%s'" % [AbilityCatalog.names(), params.get("ability")])
		return
	node.set("ability", flags)


func _number(key: String, fallback: float) -> float:
	if not _header.has(key):
		return fallback
	var value: String = _header[key][0]
	if not value.is_valid_float():
		_err(_header[key][1], "'%s' must be a number, got '%s'" % [key, value])
		return fallback
	return value.to_float()


func _add(parent: Node, node: Node, root: Node, node_name: String = "") -> void:
	if node_name != "":
		node.name = node_name
	parent.add_child(node)
	node.owner = root


func _centre(cell: Vector2i) -> Vector2:
	return Vector2(cell * TILE) + Vector2(TILE, TILE) / 2.0


func _unique_name(base_name: String) -> String:
	var unique := ""
	while unique == "" or _taken.has(unique):
		var n: int = _counters.get(base_name, 0) + 1
		_counters[base_name] = n
		unique = base_name if n == 1 else "%s%d" % [base_name, n]
	return unique


func _style_exit(area: Area2D) -> void:
	area.set("scale_factor", 0.3)


func _place_object(root: Node, containers: Dictionary, entity: Dictionary) -> void:
	var ch: String = entity["char"]
	var cell: Vector2i = entity["cell"]
	var kind: Array = KINDS[ch]
	var params: Dictionary = entity.get("params", {})
	var line: int = entity.get("line", 0)
	var scene_path: String = kind[0]
	var base_name: String = kind[2]
	if ch == "D":
		var preset := str(params.get("preset", "hound"))
		if not HOUND_PRESETS.has(preset):
			_err(line, "unknown hound preset '%s' (hound, runner or leaper)" % preset)
			return
		scene_path = HOUND_PRESETS[preset][0]
		base_name = HOUND_PRESETS[preset][1]
	var node: Node2D = load(scene_path).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	var container: Node = root if kind[1] == "" else containers[kind[1]]
	var extra_keys: Array[String] = []
	var corner := Vector2(cell * TILE)

	match ch:
		"H":
			node.set("x_scale", entity["length"])
			node.position = corner
		"d", "m":
			node.set("platform_length", entity["length"])
			node.position = corner
		"C":
			node.position = corner + Vector2(TILE / 2.0, TILE - roundf((node as Checkpoint).pole_base_offset().y))
		"G", "b":
			node.position = corner
		"R", "c", "w", "v", "O":
			node.position = corner + Vector2(TILE / 2.0, 0)
		"D":
			node.position = corner + Vector2(TILE / 2.0, TILE - HOUND_RADIUS)
		"~":
			node.position = corner
		"x":
			node.position = corner + Vector2(TILE, 0)
		_:
			node.position = _anchored(cell, ANCHORS.get(ch, ""))
	if ch in "LAPWDM" and node.get("debug_draw") != null:
		node.set("debug_draw", false)

	if ch == "c":
		extra_keys.append("solid")
		if str(params.get("solid", "false")) == "true":
			node.set("segment_settings_resource", load(SOLID_SEGMENT_DATA))
			container = containers["SolidChains"]
	if ch == "T":
		extra_keys.append_array(["happy", "sad"])
	if ch == "m" or ch == "*" or ch == "=":
		extra_keys.append("path")
	if ch == "D":
		extra_keys.append("preset")
	if ch == "~":
		extra_keys.append_array(["start_row", "stop_row"])
	if ch == "a":
		extra_keys.append("ability")

	_add(container, node, root, _unique_name(base_name))
	_apply_params(node, entity, extra_keys)
	if ch == "X" and not Spider.MODES.has(str(node.get("thread"))):
		_err(line, "unknown spider thread '%s' (%s)" % [node.get("thread"), ", ".join(Spider.MODES)])
	if ch == "J":
		node.position = _centre(cell) - Vector2.UP.rotated(node.rotation) * (TILE / 2.0)

	if ch == "T":
		root.set_editable_instance(node, true)
		_place_teleport(node, entity, params, line)
	elif ch == "m":
		_place_path(node, entity, params, line)
	elif ch == "*" or ch == "=":
		_place_rail(node, entity, params, line)
	elif ch == "x":
		_place_crate(entity)
	elif ch == "K":
		_place_crusher(node, entity)
	elif ch == "~":
		_place_tide(node, params, line)
	elif ch == "%" or ANCHORS.get(ch, "") == "area":
		node.position = _area_centre(node, cell)
	elif ch == "a":
		_place_shrine(node, params, line)


func _anchored(cell: Vector2i, anchor: String) -> Vector2:
	if anchor == "bottom":
		return Vector2(cell * TILE) + Vector2(TILE / 2.0, TILE)
	return _centre(cell)


func _area_centre(node: Node, cell: Vector2i) -> Vector2:
	return Vector2(cell * TILE) + Vector2(Vector2i(node.get("size")) * TILE) / 2.0


func _place_scene(root: Node, container: Node, entity: Dictionary) -> void:
	var params: Dictionary = entity["params"]
	var line: int = entity["line"]
	var path: String = params["scene"]
	var anchor := str(params.get("anchor", "centre"))
	if not ResourceLoader.exists(path, "PackedScene"):
		_err(line, "scene '%s' does not exist" % path)
		return
	if not anchor in ["centre", "bottom", "area", "side"]:
		_err(line, "unknown anchor '%s' (centre, bottom, area or side)" % anchor)
		return
	var instance: Node = load(path).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	var node := instance as Node2D
	if node == null or (anchor == "area" and node.get("size") == null):
		_err(line, "'%s' is not a Node2D%s" % [path, " with a size" if anchor == "area" else ""])
		instance.free()
		return
	_add(container, node, root, _unique_name(node.name))
	if node.get("debug_draw") != null:
		node.set("debug_draw", false)
	_apply_params(node, entity, ["scene", "anchor"])
	node.position = _area_centre(node, entity["cell"]) if anchor == "area" else _anchored(entity["cell"], anchor)
	if anchor == "side":
		_grow_from_side(node, entity["cell"], line)


func _grow_from_side(node: Node2D, cell: Vector2i, line: int) -> void:
	for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if _is_solid(cell + side):
			node.position += Vector2(side) * TILE / 2.0
			node.rotation = Vector2(side).angle() + PI / 2.0
			return
	_err(line, "nothing solid next to cell (%d,%d) to grow from" % [cell.x, cell.y])


func _apply_params(node: Node, entity: Dictionary, extra_keys: Array) -> void:
	var params: Dictionary = entity.get("params", {})
	for key: String in params:
		if extra_keys.has(key):
			continue
		_set_param(node, key, params[key], entity.get("line", 0), [])


func _set_param(node: Node, key: String, text: String, line: int, extra_allowed: Array) -> void:
	var type := -1
	var names: Array[String] = []
	for prop in node.get_property_list():
		if prop["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and prop["usage"] & PROPERTY_USAGE_STORAGE:
			names.append(prop["name"])
			if prop["name"] == key:
				type = prop["type"]
	if COMMON_PROPERTIES.has(key) or extra_allowed.has(key):
		type = typeof(node.get(key))
	if type == -1:
		_err(line, "'%s' has no property '%s' (available: %s)" % [node.name, key, ", ".join(names + COMMON_PROPERTIES)])
		return
	var value: Variant = str_to_var(text)
	if value == null and text != "null":
		value = text
	if type == TYPE_COLOR and value is String and value.begins_with("#"):
		value = Color.html(value)
	if type == TYPE_STRING_NAME and value is String:
		value = StringName(value)
	if type == TYPE_OBJECT and value is String:
		if not ResourceLoader.exists(value):
			_err(line, "'%s': resource '%s' does not exist" % [key, value])
			return
		value = load(value)
	if typeof(value) != type and not (type == TYPE_FLOAT and value is int) and type != TYPE_OBJECT and type != TYPE_NIL:
		_err(line, "'%s' on '%s' expects %s, got '%s'" % [key, node.name, type_string(type), text])
		return
	node.set(key, value)


func _place_teleport(node: Node2D, entity: Dictionary, params: Dictionary, line: int) -> void:
	var cell: Vector2i = entity["cell"]
	var marker_names := {"happy": "HappyPath", "sad": "SadPath"}
	for key: String in marker_names:
		var digit: String = params.get(key, "")
		var target: Variant = null
		for c: Vector2i in _grid:
			if _grid[c] == digit and digit != "":
				target = c
		if target == null:
			var where := "line %d" % line if line > 0 else "no object line"
			_cell_err(cell, "teleport has no partner: '%s=%s' does not name a destination digit on the map (%s)" % [key, digit, where])
			return
		var marker: Node2D = node.get_node(marker_names[key])
		marker.position = _centre(target) - node.position


func _place_path(node: Path2D, entity: Dictionary, params: Dictionary, line: int) -> void:
	if not params.has("path"):
		_cell_err(entity["cell"], "moving platform needs a path=x,y;x,y;... object line")
		return
	var curve := Curve2D.new()
	curve.add_point(Vector2.ZERO)
	for waypoint in _waypoints(params, line, "moving platform"):
		curve.add_point(Vector2(waypoint * TILE) - node.position)
	if str(params.get("loop", "false")) == "true":
		curve.add_point(Vector2.ZERO)
	node.curve = curve


func _waypoints(params: Dictionary, line: int, what: String) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for part: String in str(params.get("path", "")).split(";", false):
		var waypoint: Variant = _parse_cell(part, line)
		if waypoint == null:
			return []
		if _is_solid(waypoint):
			_cell_err(waypoint, "%s path goes through a solid tile" % what)
		cells.append(waypoint)
	return cells


func _place_rail(node: Node2D, entity: Dictionary, params: Dictionary, line: int) -> void:
	var points := PackedVector2Array([Vector2.ZERO])
	for waypoint in _waypoints(params, line, "rail hook" if entity["char"] == "=" else "rail saw"):
		points.append(_centre(waypoint) - node.position)
	if points.size() == 1:
		points.append(Vector2.ZERO)
	node.set("points", points)


func _place_crate(entity: Dictionary) -> void:
	var cell: Vector2i = entity["cell"]
	for offset in [Vector2i(1, 0), Vector2i(0, -1), Vector2i(1, -1)]:
		if _is_solid(cell + offset):
			_cell_err(cell, "the hook crate's 2x2 block overlaps a solid tile at (%d,%d)" % [cell.x + offset.x, cell.y + offset.y])
			return


func _place_crusher(node: Node2D, entity: Dictionary) -> void:
	var cell: Vector2i = entity["cell"]
	var size: Vector2i = node.get("size")
	for x in size.x:
		for y in size.y:
			if _is_solid(cell + Vector2i(x, y)):
				_cell_err(cell, "the crusher's %dx%d block overlaps a solid tile at (%d,%d)" % [size.x, size.y, cell.x + x, cell.y + y])
				return
	node.position = Vector2(cell * TILE) + Vector2(size * TILE) / 2.0


func _place_tide(node: Node2D, params: Dictionary, line: int) -> void:
	var rows := {"start_row": "start_height", "stop_row": "stop_height"}
	for key: String in rows:
		if not params.has(key):
			continue
		var row := str(params[key])
		if not row.is_valid_int():
			_err(line, "'%s' must be a cell row, got '%s'" % [key, row])
			continue
		node.set(rows[key], float(row.to_int() * TILE))


func _place_spikes(root: Node, container: Node, entity: Dictionary) -> void:
	var cell: Vector2i = entity["cell"]
	var facing: Vector2i = entity["solid_side"]
	var corner := Vector2(cell * TILE)
	var centre: Vector2
	var angle := 0.0
	match facing:
		Vector2i.DOWN:
			centre = corner + Vector2(2 * TILE, -TILE)
		Vector2i.UP:
			angle = PI
			centre = corner + Vector2(2 * TILE, 2 * TILE)
		Vector2i.LEFT:
			angle = PI / 2.0
			centre = corner + Vector2(2 * TILE, 2 * TILE)
		_:
			angle = -PI / 2.0
			centre = corner + Vector2(-TILE, 2 * TILE)
	var node: Node2D = load(KINDS["^"][0]).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	_add(container, node, root, _unique_name("Spikes"))
	node.rotation = angle
	node.position = centre - SPIKE_CENTRE_OFFSET.rotated(angle)
