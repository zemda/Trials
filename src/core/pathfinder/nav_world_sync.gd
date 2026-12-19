class_name NavWorldSync
extends RefCounted
## The map plus the cells of nav blockers. Blocker changes wait until the world has been still for
## SETTLE_TICKS, then each graph is updated one cluster of nearby cells per tick.

const SETTLE_TICKS := 8
const HOLD_LIMIT_TICKS := 20

var snapshot: TileSnapshot

var _tiles: TileSnapshot
var _blocked: Dictionary[Vector2i, bool] = {}
var _pending: Dictionary[Vector2i, bool] = {}
var _first_change := 0
var _last_change := 0
var _stale: Dictionary[String, Dictionary] = {}


func _init(tiles: TileSnapshot, blocked: Dictionary[Vector2i, bool]) -> void:
	_tiles = tiles
	snapshot = tiles.duplicate_snapshot()
	_blocked = blocked
	for cell in blocked:
		snapshot.kinds[snapshot.index(cell)] = TileSnapshot.Kind.SOLID


func is_settled() -> bool:
	return _pending.is_empty() and _stale.is_empty()


## true when some change now waits to be applied
func set_blocked(wanted: Dictionary[Vector2i, bool]) -> bool:
	var was_empty := _pending.is_empty()
	for cell in _blocked:
		if not wanted.has(cell):
			_pending[cell] = true
	for cell in wanted:
		if not _blocked.has(cell):
			_pending[cell] = true
	_blocked = wanted
	if _pending.is_empty():
		return false
	var now := Engine.get_physics_frames()
	if was_empty:
		_first_change = now
	_last_change = now
	return true


## Once per physics tick, returns the graph it updated if any. can_apply must be false while a graph
## is being built from the snapshot.
func step(graphs: Dictionary[String, PlatformGraph], can_apply: bool) -> PlatformGraph:
	if not _pending.is_empty() and can_apply:
		var now := Engine.get_physics_frames()
		if now - _last_change >= SETTLE_TICKS or now - _first_change >= HOLD_LIMIT_TICKS:
			_apply_pending(graphs.keys())
	if _stale.is_empty():
		return null
	var key: String = _stale.keys()[0]
	var cells: Array[Vector2i] = []
	cells.assign(_stale[key].keys())
	cells.sort()
	_stale.erase(key)
	var graph := graphs[key]
	var count := graph.cluster_size(cells)
	if count < cells.size():
		var rest: Dictionary[Vector2i, bool] = {}
		for cell in cells.slice(count):
			rest[cell] = true
		_stale[key] = rest
		cells.resize(count)
	graph.update(cells)
	return graph


func _apply_pending(keys: Array[String]) -> void:
	keys.sort()
	for cell in _pending:
		var kind := TileSnapshot.Kind.SOLID if _blocked.has(cell) else _tiles.kind_at(cell)
		var index := snapshot.index(cell)
		if snapshot.kinds[index] == kind:
			continue
		snapshot.kinds[index] = kind
		for key in keys:
			if not _stale.has(key):
				_stale[key] = {} as Dictionary[Vector2i, bool]
			_stale[key][cell] = true
	_pending.clear()
