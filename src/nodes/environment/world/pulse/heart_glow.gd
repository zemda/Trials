class_name HeartGlow
extends Sprite2D

const GONE := 0.6
const SECOND := 0.2
const FADE := 11.0
const SMALL := 0.6

var _age := GONE
var _view: RigView


func _ready() -> void:
	(get_parent() as Heartbeat).beat.connect(_start)
	_show(false)


func _process(delta: float) -> void:
	_age += delta
	var knock := exp(-_age * FADE)
	if _age > SECOND:
		knock = maxf(knock, 0.6 * exp(-(_age - SECOND) * FADE))
	global_position = (_view.shown_pose() as RigPose).points[RigPose.CHEST]
	scale = Vector2.ONE * lerpf(1.0, SMALL, knock)
	modulate.a = knock
	if _age >= GONE:
		_show(false)


func _start() -> void:
	_view = (GameManager.get_player().get_node(^"Rig") as PlayerRig).view as RigView
	_age = 0.0
	_show(true)


func _show(on: bool) -> void:
	visible = on
	set_process(on)
