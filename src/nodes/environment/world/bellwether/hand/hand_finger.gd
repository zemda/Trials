class_name HandFinger
extends Node2D
## one finger from the wrist to the nail

# of its place on the palm, where its bone starts at the wrist
const GATHERED := 0.36
const EDGE := 14.0
const NAIL_BACK := 0.45

## px from the middle of the palm toward the thumb, px from the wrist to the knuckle
@export var across := 0.0
@export var along := 43.0
@export var bones := Vector3(28.0, 18.0, 12.0)
## each bone spreads that much less than the one before
@export var closes := 1.0
## Hz
@export var loose := 8.0
@export var nail_lifts := 2.8

var _knuckle := RigSpring.new(8.0, 0.55)
var _claw := RigSpring.new(6.0, 0.5)

@onready var _palm: Sprite2D = get_node_or_null(^"Palm")
@onready var _bones: Array[Sprite2D] = [$One, $Two, $Three]
@onready var _nail: Sprite2D = $Nail


func _ready() -> void:
	_knuckle.frequency = loose
	_claw.frequency = loose * 0.8


func bend(knuckle: float, claw: float, delta: float) -> void:
	_knuckle.step(knuckle, delta)
	_claw.step(claw, delta)


func snap(knuckle: float, claw: float, kick: float) -> void:
	_knuckle.snap(knuckle)
	_claw.snap(claw)
	_knuckle.velocity = kick


func twitch() -> void:
	_claw.velocity += 7.0


func is_still() -> bool:
	return _knuckle.velocity == 0.0 and _claw.velocity == 0.0


func lay(hand: HandBones, splay: float, last: float) -> void:
	var at := hand.wrist + hand.along * along + hand.across * across
	if _palm != null:
		var from := hand.wrist + hand.across * across * GATHERED
		_put(_palm, from, (at - from) / along, hand.side)
	var turned := _knuckle.value
	var way := Vector2.ZERO
	var spread := splay
	for i in 3:
		way = (hand.along * cos(spread) + hand.across * sin(spread)) * cos(turned) + hand.inward * sin(turned)
		_put(_bones[i], at, way, hand.side)
		at += way * bones[i]
		turned += _claw.value if i == 0 else last
		spread *= closes
	_put(_nail, at - way * bones.z * NAIL_BACK - hand.inward * nail_lifts, way, hand.side)


static func _put(bone: Sprite2D, at: Vector2, way: Vector2, side: float) -> void:
	var seen := maxf(way.length(), 0.12)
	var to := way / seen
	bone.transform = Transform2D(Vector2(-to.y, to.x) * side, -way if seen > 0.12 else -to * seen, at)
