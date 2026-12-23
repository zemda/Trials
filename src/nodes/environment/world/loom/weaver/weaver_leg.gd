class_name WeaverLeg
extends Node2D
## One of her legs. Its foot stays where it stands until somebody wants it elsewhere. All places are px from the floor under her.

const TILE := 16.0
## px of a drawn bone that lie before its first joint, and beyond both
const JOINTS := 14.0
## px and px/s from where it stands again
const SETTLED := Vector2(3.0, 60.0)
## tiles from its hip to its foot, between them a raised leg folds
const FOLDS_UP := Vector2(18.0, 11.0)

## in tiles, where it grows out of her, from her middle
@export var hip := Vector2.ZERO
## in tiles, where it stands, from the floor under her
@export var hold := Vector2.ZERO
@export var upper := 11.0
@export var lower := 13.0
## the side its knee gives way to
@export var bends := Vector2.UP
@export_group("Tied")
## in tiles, where its foot is once it is tied to her, from her middle
@export var tucks := Vector2.ZERO
@export var bends_tied := Vector2.DOWN
## its length then, seen from the front it is folded towards us
@export var folds := 0.5

var root := Vector2.ZERO
var foot := Vector2.ZERO
var stands := true
## from 0 to 1, its tip before it comes down
var glow := 0.0
## she would hide its tip: its knee goes up and out, its shin in front of her until it comes down
var raised := false:
	set(on):
		raised = on
		_lower.z_index = 2 if on else 0

var _goal := Vector2.ZERO
var _bound := false
var _tucked := false
## seconds it still stands where it came down
var _stays := 0.0
var _swing := RigSpringVector.new(3.2, 0.72)
var _fold := RigSpring.new(2.6, 0.8)
var _folded := 0.5
## it swings over when the leg folds the other way
var _knee := RigSpringVector.new(5.0, 0.8)
## px between the joints of the pictures
var _drawn := Vector2.ONE
var _side := 1.0

@onready var _upper: Sprite2D = $Upper
@onready var _lower: Sprite2D = $Lower
@onready var _tip: Sprite2D = $Lower/Tip


func _ready() -> void:
	_drawn = Vector2(_upper.texture.get_width(), _lower.texture.get_width()) - Vector2.ONE * JOINTS
	_side = -1.0 if hip.x < 0.0 else 1.0


func home() -> Vector2:
	return hold * TILE


## at once, without a step
func put(at: Vector2) -> void:
	foot = at
	_goal = at
	stands = true
	_tucked = false
	_stays = 0.0
	glow = 0.0
	_lower.z_index = 0


## as if it had been there for long
func settle(middle: Vector2) -> void:
	root = middle + hip * TILE
	if _tucked:
		foot = middle + tucks * TILE
		_goal = foot
		_swing.snap(foot)
	_fold.snap(float(_tucked))
	_knee.snap(_bent())
	_pose()


func is_bound() -> bool:
	return _bound


func bind() -> void:
	_bound = true
	z_index = 1
	tuck()


## it hangs on her and goes where she goes
func tuck(to := folds) -> void:
	_folded = to
	raised = false
	glow = 0.0
	_stays = 0.0
	reach(foot, 3.0, 0.45)
	_tucked = true


func is_tucked() -> bool:
	return _tucked


func free_from_her() -> void:
	_bound = false
	_tucked = false
	raised = false
	z_index = 0


func is_home_near() -> bool:
	return root.distance_to(home()) < (upper + lower) * TILE * 0.96


func go_home(after := 0.0) -> void:
	if _bound:
		return
	_stays = after
	if after == 0.0:
		reach(home())


func reach(at: Vector2, frequency := 3.2, damping := 0.72) -> void:
	if stands:
		stands = false
		_swing.snap(foot)
	_tucked = false
	_swing.frequency = frequency
	_swing.damping = damping
	_goal = at


func tick(middle: Vector2, turn: float, delta: float) -> void:
	root = middle + (hip * TILE).rotated(turn)
	if _tucked:
		_goal = middle + (tucks * TILE).rotated(turn)
	if _stays > 0.0:
		_stays -= delta
		if _stays <= 0.0:
			glow = 0.0
			reach(home())
	if not stands:
		foot = _swing.step(_goal, delta)
		stands = not _tucked and foot.distance_to(_goal) < SETTLED.x and _swing.velocity.length() < SETTLED.y
		if stands:
			foot = _goal
			raised = raised and foot != home()
	_fold.step(float(_tucked), delta)
	_knee.step(_bent(), delta)
	_pose()


func _bent() -> Vector2:
	var long := lerpf(1.0, _folded, _fold.value) * TILE
	if raised:
		var folds_up := smoothstep(FOLDS_UP.x, FOLDS_UP.y, root.distance_to(foot) / TILE)
		# what is a little inside of its hip still lies on its own side
		var aside := signf(_goal.x - hip.x * TILE * 0.65)
		return TwoBone.joint(root, foot, lerpf(upper, lower * 0.9, folds_up) * long, lower * long, Vector2(aside, -0.6))
	return TwoBone.joint(root, foot, upper * long, lower * long, bends_tied if _tucked else bends)


## the bones reach from joint to joint whatever the knee does
func _pose() -> void:
	var knee := _knee.value
	_upper.position = root
	_upper.rotation = (knee - root).angle()
	_upper.scale = Vector2(root.distance_to(knee) / _drawn.x, _side)
	_lower.position = knee
	_lower.rotation = (foot - knee).angle()
	_lower.scale = Vector2(knee.distance_to(foot) / _drawn.y, _side)
	_tip.modulate.a = glow
