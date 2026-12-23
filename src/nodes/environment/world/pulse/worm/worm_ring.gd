class_name WormRing
extends MuscleRing
## a ring round a worm's road, a worm holds it open and then a beat shuts it and bites the worm in two

signal bit

const DRAWN_IN := 0.14
## px its picture is wider on both sides and longer below
const HANGS_OVER := Vector2(12.0, 14.0)

var _road: WormRoad
var _from := 0.0
var _to := 0.0
var _was_tense := false

@onready var _flesh: Node2D = $Flesh
@onready var _curtain: NinePatchRect = $Flesh/Curtain
@onready var _rim: Sprite2D = $Flesh/Rim


func _ready() -> void:
	super()
	# after the worms and before him
	process_physics_priority = -2
	add_to_group(LevelManager.RESETS)
	_find_road.call_deferred()


func _physics_process(delta: float) -> void:
	_rim.visible = _road != null and _road.in_dark and _road.is_awake()
	if _road == null or not _road.is_awake():
		return
	var tense := _heart.is_tense()
	if not tense:
		held = _road.is_held(_from, _to)
	elif not _was_tense:
		var is_in_it := _shape.disabled and _way.intersects(_player.body_rect())
		held = not is_in_it and _road.cut(_from, _to)
		if held:
			bit.emit()
	_was_tense = tense
	super(delta)
	# the road is watched also between beats
	set_physics_process(true)


func reset() -> void:
	held = false
	_was_tense = false


# it draws up out of the worm's way, a floor ring's halves would leave a post across the road
func _lay_out() -> void:
	var extent := Vector2(wide, thick) * CELL
	_flesh.position = Vector2(sin(_heart.age * 90.0) * SHAKE if _heart.is_trembling() else 0.0, -extent.y)
	var long := extent.y * lerpf(1.0, DRAWN_IN, clampf(_open, 0.0, 1.0))
	_curtain.position.x = -extent.x * 0.5 - HANGS_OVER.x
	_curtain.size = Vector2(extent.x + HANGS_OVER.x * 2.0, long + HANGS_OVER.y)
	_rim.position.y = long + HANGS_OVER.y * 0.3


func _find_road() -> void:
	var half := wide * CELL / 2.0
	for road: WormRoad in get_tree().get_nodes_in_group(WormRoad.GROUP):
		var middle := road.distance_of(global_position)
		if road.place_at(middle).distance_to(global_position) < WormRoad.TILE:
			_road = road
			_from = middle - half
			_to = middle + half
			return
	push_error("%s is on no road" % name)
