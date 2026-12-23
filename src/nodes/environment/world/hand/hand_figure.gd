class_name BoneHandFigure
extends Node2D
## The bones of a big hand, seen from its palm. Wrist and tips are led, what is between them bends by itself.

enum { THUMB, INDEX, MIDDLE, RING, LITTLE }

## from the wrist, in px of the palm
const KNUCKLES: Array[Vector2] = [Vector2(-32.0, 34.0), Vector2(-46.0, 101.0), Vector2(-17.0, 117.0), Vector2(14.0, 115.0), Vector2(43.0, 97.0)]
const LENGTHS: Array[Vector3] = [Vector3(56.0, 42.0, 34.0), Vector3(56.0, 40.0, 33.0), Vector3(62.0, 44.0, 35.0), Vector3(58.0, 41.0, 34.0), Vector3(47.0, 34.0, 29.0)]
const WIDTHS: Array[float] = [1.12, 1.0, 1.04, 1.0, 0.86]
## where a finger goes when it has to bend, towards the viewer above all
const BULGE: Array[Vector3] = [Vector3(-0.9, -0.1, 0.8), Vector3(-0.42, -0.4, 1.0), Vector3(-0.1, -0.4, 1.0), Vector3(0.1, -0.4, 1.0), Vector3(0.42, -0.4, 1.0)]
## the last joint bends less than the one before it
const LAST_BEND := 1.62
const MOST_BEND := 2.1
const PER_FINGER := 3
## length of a bone in its picture, and where its upper joint is
const DRAWN: Array[float] = [58.0, 40.0, 34.0]
const JOINT := 12.0
const EYE := 900.0
## how far its finger ends lie before what it holds
const OVER := 2
## s until it has closed round somebody, and how far its palm still looks down then
const CLOSES_IN := 0.36
const HOLDS_AT := 0.06

@export var bones: Array[Texture2D]
## how stiff the fingers follow the hand (1/s)
@export var stiffness := 34.0
@export_range(0.1, 2.0) var damping := 0.62
## radians the palm turns with the arm at most
@export var turns_by := 0.3
## how fast the arm comes after the wrist (1/s)
@export var arm_follows := 7.0

var wrist := Vector2.ZERO
## 0 the palm looks at the viewer, towards 1 down at the ground
var pitch := 0.0
## where the arm comes from, radians away from straight up
var arm_angle := 0.0
## where the fingers want to be, from the wrist, z towards the viewer
var wanted := PackedVector3Array()
## where they want to be instead while it has somebody in it, none for nobody
var grip := PackedVector3Array()
## no tip goes below it
var ground := INF
var tips := PackedVector3Array()

var _closed := 0.0
var _speeds := PackedVector3Array()
var _elbow := Vector2.ZERO
var _pieces: Array[Sprite2D] = []

@onready var _palm: Sprite2D = $Palm
@onready var _forearm: Sprite2D = $Forearm
@onready var _sleeve: Sprite2D = $Sleeve


func _ready() -> void:
	tips.resize(KNUCKLES.size())
	_speeds.resize(KNUCKLES.size())
	for finger in KNUCKLES.size():
		for bone in PER_FINGER:
			var piece := Sprite2D.new()
			piece.texture = bones[bone]
			piece.centered = false
			piece.offset = Vector2(-bones[bone].get_width() * 0.5, -JOINT)
			piece.material = _palm.material
			add_child(piece)
			_pieces.append(piece)


## every sprite of it, the farthest first
func parts() -> Array[Sprite2D]:
	var all: Array[Sprite2D] = [_sleeve, _forearm, _palm]
	all.append_array(_pieces)
	return all


## its finger ends lie before what it has got
func close_over(has: bool) -> void:
	for finger: int in [INDEX, MIDDLE, RING]:
		for bone in range(1, PER_FINGER):
			_pieces[finger * PER_FINGER + bone].z_index = OVER if has else 0


## there at once, without a swing
func settle() -> void:
	_elbow = _elbow_over(wrist)
	for finger in tips.size():
		tips[finger] = _aim(finger)
		_speeds[finger] = Vector3.ZERO
	_lay_out()
	for part in parts():
		part.reset_physics_interpolation()


func step(delta: float) -> void:
	_closed = 0.0 if grip.is_empty() else minf(_closed + delta / CLOSES_IN, 1.0)
	_elbow = _elbow.lerp(_elbow_over(wrist), 1.0 - exp(-arm_follows * delta))
	for finger in tips.size():
		_speeds[finger] += ((_aim(finger) - tips[finger]) * stiffness * stiffness - _speeds[finger] * 2.0 * damping * stiffness) * delta
		tips[finger] += _speeds[finger] * delta
		if tips[finger].y > ground:
			tips[finger].y = ground
			_speeds[finger] *= Vector3(0.6, 0.0, 0.6)
		var from := _knuckle(finger)
		var reach := LENGTHS[finger].x + LENGTHS[finger].y + LENGTHS[finger].z
		var held := from + (tips[finger] - from).limit_length(reach * 0.985)
		if held != tips[finger]:
			_speeds[finger] = _speeds[finger].lerp((held - tips[finger]) / delta + _speeds[finger], 0.5).limit_length(3000.0)
			tips[finger] = held
	_lay_out()


## px its lowest bone is over or under a height
func lowest() -> float:
	var low := -INF
	for tip in tips:
		low = maxf(low, tip.y)
	return low


func _elbow_over(point: Vector2) -> Vector2:
	return point + Vector2.UP.rotated(arm_angle) * 620.0


func _tilt() -> float:
	return _turned((wrist - _elbow).angle() - PI * 0.5)


func _turned(angle: float) -> float:
	return clampf(angle * 0.6, -turns_by, turns_by)


## of the length of its palm
func _seen_share() -> float:
	return cos(lerpf(pitch, HOLDS_AT, smoothstep(0.0, 1.0, _closed)) * PI * 0.5)


## where a tip wants to be, the fingers go on where the arm comes from
func _aim(finger: int) -> Vector3:
	var to := wanted[finger] if grip.is_empty() else wanted[finger].lerp(grip[finger], smoothstep(0.0, 1.0, _closed))
	var seen := Vector2(to.x, to.y).rotated(_turned(arm_angle))
	return Vector3(wrist.x + seen.x, wrist.y + seen.y, to.z)


func _knuckle(finger: int) -> Vector3:
	var at := KNUCKLES[finger]
	var share := _seen_share()
	var seen := Vector2(at.x, at.y * share).rotated(_tilt())
	return Vector3(wrist.x + seen.x, wrist.y + seen.y, at.y * sqrt(1.0 - share * share) * 0.7)


func _lay_out() -> void:
	var tilt := _tilt()
	var share := _seen_share()
	_palm.position = wrist
	_palm.rotation = tilt
	_palm.scale = Vector2(1.0, maxf(share, 0.3))
	_palm.set_instance_shader_parameter(&"lean", sqrt(1.0 - share * share))
	var up := (wrist - _elbow).angle() - PI * 0.5
	_forearm.position = wrist
	_forearm.rotation = up
	_sleeve.position = wrist - Vector2.DOWN.rotated(up) * 176.0
	_sleeve.rotation = up * 1.25
	for finger in KNUCKLES.size():
		_lay_finger(finger)


## the three bones lie on a bow over the line from the knuckle to the tip
func _lay_finger(finger: int) -> void:
	var from := _knuckle(finger)
	var lengths := LENGTHS[finger]
	var way := tips[finger] - from
	var bend := _bend_for(way.length(), lengths)
	var line := way.normalized()
	var aside := (BULGE[finger] - line * BULGE[finger].dot(line)).normalized()
	var first := Vector2(lengths.x, 0.0)
	var second := first + Vector2.from_angle(-bend) * lengths.y
	var third := second + Vector2.from_angle(-bend * LAST_BEND) * lengths.z
	var turned := -third.angle()
	var last := from
	# closing on the ground it does not reach through it
	var lowest_at := INF if grip.is_empty() else maxf(from.y, ground)
	var ends: Array[Vector2] = [first, second, third]
	for bone in PER_FINGER:
		var bow := ends[bone].rotated(turned)
		var next := from + line * bow.x + aside * bow.y
		next.y = minf(next.y, lowest_at)
		_lay_bone(_pieces[finger * PER_FINGER + bone], last, next, lengths[bone] / DRAWN[bone], WIDTHS[finger], lengths[bone])
		last = next


func _lay_bone(piece: Sprite2D, from: Vector3, to: Vector3, drawn: float, wide: float, length: float) -> void:
	var seen := Vector2(to.x - from.x, to.y - from.y)
	var closer := 1.0 + from.z / EYE
	piece.position = Vector2(from.x, from.y)
	piece.rotation = seen.angle() - PI * 0.5
	piece.scale = Vector2(wide * closer, maxf(seen.length() / length, 0.22) * drawn)
	piece.set_instance_shader_parameter(&"lean", clampf((to.z - from.z) / length, -0.95, 0.95))
	piece.set_instance_shader_parameter(&"depth", from.z)


static func _bend_for(chord: float, lengths: Vector3) -> float:
	var low := 0.0
	var high := MOST_BEND
	for i in 11:
		var middle := (low + high) * 0.5
		var end := Vector2(lengths.x, 0.0) + Vector2.from_angle(middle) * lengths.y + Vector2.from_angle(middle * LAST_BEND) * lengths.z
		if end.length() > chord:
			low = middle
		else:
			high = middle
	return low
