class_name VeinBranch
extends Heartbeat
## a heart of its own: whatever hangs under it hears only the knots it leaves the vein at

const RUN := Heartbeat.TENSE
## where on the rim of a ring it holds, an eighth of a turn above the middle
const EIGHTH := sqrt(0.5)

## the drawing of the vein it leaves
@export var way: VeinWay
@export var knots_heard := PackedInt32Array()
## s it stays bright after a beat, as long as what it moves is moved
@export var lasts := Heartbeat.SLACK
@export var thread: PackedScene
## how far it hangs on its way over the skin, a part of its length
@export var sag := 0.16

var _heard := 0
## of each knot what leaves there
var _threads := {}

@onready var _vein := Vein.of(self)


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	# before the vein, so a beat of this tick is nothing old
	process_physics_priority = -3
	for knot in knots_heard:
		way.thicken(knot)
		_threads[knot] = _grow(knot)
	_vein.moved.connect(_on_moved)
	_vein.struck.connect(_hear)
	set_process(false)


func _physics_process(delta: float) -> void:
	age += delta


func _process(_delta: float) -> void:
	for line: VeinThread in _threads[_heard]:
		line.shine(age / RUN, 1.0 - age / lasts)
	if age >= lasts:
		set_process(false)
		_rest()


func _hear(knot: int) -> void:
	if knot in knots_heard:
		_rest()
		_heard = knot
		_beat()
		set_process(true)


func _on_moved() -> void:
	if _vein.is_here():
		_rest()


func reset() -> void:
	super()
	set_process(false)
	_rest()


func _rest() -> void:
	for knot: int in _threads:
		if is_processing() and knot == _heard:
			continue
		for line: VeinThread in _threads[knot]:
			line.rest(_vein.rank(knot) >= 0)


func _grow(knot: int) -> Array[VeinThread]:
	var from := to_local(way.to_global(way.place(knot)))
	var lines: Array[VeinThread] = []
	for child in get_children():
		var target := child as Node2D
		if target != null:
			var line: VeinThread = thread.instantiate()
			add_child(line, false, INTERNAL_MODE_FRONT)
			line.lay(from, _root(target, from), sag)
			lines.append(line)
	return lines


## where the thread goes in: the hole a gust blows out of, the nearer end of a cushion, the hold of a ring
func _root(target: Node2D, from: Vector2) -> Vector2:
	var gust := target as WindZone
	if gust != null:
		var out := gust.direction.normalized()
		return target.position - out * out.abs().dot(Vector2(gust.size)) * WindZone.TILE / 2.0
	var side := target.transform.affine_inverse() * from
	var patch := target as SoftPatch
	if patch != null:
		return patch.transform * Vector2(patch.long * SoftPatch.CELL / 2.0 * signf(side.x), 0.0)
	var ring := target as MuscleRing
	if ring != null:
		var size := Vector2(ring.wide, ring.thick) * MuscleRing.CELL
		return ring.transform * (Vector2(side.sign() * EIGHTH * size - Vector2(0.0, size.y)) / 2.0)
	return target.position
