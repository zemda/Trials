class_name ForkLight
extends Line2D
## light runs up a road's trail as long as a beat would send a half that way

signal opened

const FADE := 0.12
## px before the fork where nothing may lie any more, less than the gap between two worms
const CLEAR := 6.0 * WormRoad.TILE

@export var road: WormRoad
@export var ring: WormRing

var _fork := 0.0
var _bite := 0.0
var _through := 0.0
var _was_open := false

@onready var _heart := Heartbeat.of(self)


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)


func _ready() -> void:
	modulate.a = 0.0
	_measure.call_deferred()


func _physics_process(delta: float) -> void:
	if not road.is_awake():
		return
	var is_open := _goes_up()
	if is_open and not _was_open:
		opened.emit()
	_was_open = is_open
	modulate.a = move_toward(modulate.a, float(is_open), delta / FADE)


func reset() -> void:
	modulate.a = 0.0
	_was_open = false


func _goes_up() -> bool:
	return (
		not road.is_held(_fork - CLEAR, _fork)
		and road.is_held(_bite, _bite)
		and road.is_held(_through, _through)
		and not _heart.is_hushed()
	)


func _measure() -> void:
	var trail := PackedVector2Array()
	for corner in road.trail:
		trail.append(to_local(road.to_global(corner * WormRoad.TILE)))
	points = trail
	var middle := road.distance_of(ring.global_position)
	var half := ring.wide * MuscleRing.CELL / 2.0
	# the ring bites a moment after the beat
	var on := road.speed * WormRoad.TILE * Heartbeat.TENSE
	_fork = road.distance_of(road.to_global(road.trail[0] * WormRoad.TILE)) - on
	_bite = middle - half - WormRoad.LEAST * WormRoad.TILE - on
	_through = middle + half + WormRoad.THROUGH - on
