class_name Fold
extends Gamble
## a pair of lips over the way: they swallow who jumps between them and spit him out of another pair, further on or back

## his head in here is in its mouth
const MOUTH := Rect2(-24.0, -20.0, 48.0, 80.0)
const SEAT := Vector2(0.0, 12.0)
## px/s
const SWALLOW := 420.0
const SPIT := Vector2(70.0, 160.0)
const HEARD := 7

## corners of the two ways through the flesh, px from here
@export var ahead_bends := PackedVector2Array()
@export var behind_bends := PackedVector2Array()

var _told := 0

@onready var _lips: FoldLips = $Lips


func _ready() -> void:
	(_ahead as FoldWay).bends = ahead_bends
	(_behind as FoldWay).bends = behind_bends
	super()


func _has_him() -> bool:
	var body := _player.body_rect()
	return MOUTH.has_point(Vector2(body.get_center().x, body.position.y) - global_position)


func _is_heard() -> bool:
	_told += 1
	return _show != null or _told <= HEARD


func _point(lean: float) -> void:
	_lips.lean = lean
	_lips.light(lean < 0.0, lean >= 0.0)


func _seat() -> Vector2:
	return _player.global_position.move_toward(global_position + SEAT, SWALLOW / Engine.physics_ticks_per_second)


func _play() -> void:
	super()
	_lips.gulp()


func _spin(phase: float) -> void:
	super(phase)
	_player.visible = _player.global_position != global_position + SEAT


func _throw(way: GambleWay) -> void:
	var held := mark
	mark = null
	super(way)
	(way as FoldWay).shine(flight)
	# only who comes back has something between his teeth
	if way == _behind:
		mark = held


func _set_down(way: GambleWay) -> void:
	set_physics_process(false)
	_lips.shut = 0.8
	_lips.light(false, false)
	(way as FoldWay).lips.spit()
	_player.global_position = way.at(1.0)
	_player.show()
	_shot.global_position = _player.global_position
	_shot.play()
	if _player.is_carried:
		_player.launch(SPIT * Vector2(way.side(), 1.0))
		_player.camera.shake(6.0, 0.3)
	if mark != null:
		LevelManager.of(self).add_child(mark.instantiate())
