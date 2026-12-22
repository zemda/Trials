class_name BoltLook
extends Node2D
## the crooked trunk of a lightning, another one with every strike, which is seen, heard and felt
## a thin line shows the way of the next one and glows up till it strikes

const BEND := 14.0

## px to each side
@export var swing := 13.0
@export var flash := 0.25
@export var shake_strength := 3.0
@export var shake_time := 0.25

var _height := 0.0
var _tween: Tween

@onready var _leader: Line2D = $"../Leader"
@onready var _lines: Array[Line2D] = [$Glow, $Core, _leader]
@onready var _thunder: AudioStreamPlayer2D = $Thunder


func _ready() -> void:
	var bolt := get_parent() as Lightning
	bolt.struck.connect(_strike)
	bolt.charged.connect(func(share: float) -> void: _leader.modulate.a = share)
	visibility_changed.connect(_change)


func fit(extent: Vector2) -> void:
	_height = extent.y
	_bend()


func _change() -> void:
	_leader.visible = not visible
	if not visible:
		_bend()


func _strike() -> void:
	_thunder.play()
	GameManager.get_player().camera.shake(shake_strength, shake_time)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, ^"modulate", Color.WHITE, flash).from(Color(3.0, 3.0, 3.0))


func _bend() -> void:
	var bends := ceili(_height / BEND)
	var points := PackedVector2Array()
	for i in bends + 1:
		points.append(Vector2(randf_range(-swing, swing), _height * (float(i) / bends - 0.5)))
	for line in _lines:
		line.points = points
