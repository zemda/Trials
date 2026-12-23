class_name HungSway
extends Node2D
## A mask on its chain swings a little behind his back. He looks or his hook is in the ring, and it hangs still.
## The rays of its light swing with its eyes, what it holds and the ring stay where they are.

const ROUND := 2.6
const CALM := 0.035
const THROWN := 0.085
## rad/s
const GROWS := 0.05
const STOPS := 0.9

var _wide := 0.0
var _phase := 0.0
var _angle := 0.0
var _hooked := false
var _gaze: PlayerGaze
var _hung: Array[Transform2D] = []

@onready var _mask: Mask = get_parent()
@onready var _chain: Sprite2D = _mask.get_node(^"Pin")
@onready var _eyes: Node2D = _mask.get_node(^"Face/Eyes")
# the replay writes down each turn of the face and the lids, so what is on them swings
@onready var _parts: Array[Node2D] = [
	_chain, _mask.get_node(^"Face/Bronze"), _mask.get_node(^"Ring/Art/Rail"),
	_mask.get_node(^"Face/Eyes/Left"), _mask.get_node(^"Face/Eyes/Right"),
	_mask.get_node(^"Face/Shut/Left"), _mask.get_node(^"Face/Shut/Right"),
]


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	_gaze = PlayerGaze.of(self)
	for part in _parts:
		_hung.append(part.transform)
	var ring: HookPoint = _mask.get_node(^"Ring")
	ring.area_entered.connect(_on_ring_entered)
	ring.area_exited.connect(_on_ring_left)


func _physics_process(delta: float) -> void:
	if _hooked or _gaze.sees(global_position):
		_wide = move_toward(_wide, 0.0, STOPS * delta)
	else:
		_wide = move_toward(_wide, CALM, GROWS * delta)
		_phase += TAU / ROUND * delta
	_swing(sin(_phase) * _wide)


func reset() -> void:
	_hooked = false
	_wide = 0.0
	_phase = 0.0
	_swing(0.0)


func _swing(angle: float) -> void:
	if angle == _angle:
		return
	_angle = angle
	var top := _chain.global_position + Vector2.UP * _chain.region_rect.size.y
	var turn := Transform2D(angle, top) * Transform2D(0.0, -top)
	for i in _parts.size():
		var frame: Transform2D = _parts[i].get_parent().global_transform
		_parts[i].transform = frame.affine_inverse() * turn * frame * _hung[i]
	_mask.look.set_instance_shader_parameter(Mask.SOURCE, _mask.look.to_local(turn * _eyes.global_position))


func _on_ring_entered(area: Area2D) -> void:
	if area.is_in_group(GrappleAnchor.GROUP):
		_hooked = true


func _on_ring_left(area: Area2D) -> void:
	if _hooked and area.is_in_group(GrappleAnchor.GROUP):
		_hooked = false
		_wide = THROWN
		# away from whoever pulled at it
		_phase = 0.0 if _gaze.eyes().x > global_position.x else PI
