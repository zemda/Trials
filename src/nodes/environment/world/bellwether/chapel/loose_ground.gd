class_name LooseGround
extends Node2D

signal threw

const HEARD := 900.0
const OVERHANG := 10.0
const STONES := 9
const ART := preload("res://assets/sprites/world/chapel/stone.svg")

@export var width := 96.0
@export var throws := 600.0
## seconds before and after the thud
@export var grace := 0.15
@export var hop := 310.0

var _since_thud := INF
var _since_jump := INF
var _took_off := 0.0
var _player: Player


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	add_to_group(Chapel.LOOSE)
	threw.connect(SoundCue.under(self, HEARD).say.bind(&"throws"))


func footfall() -> void:
	_since_thud = 0.0


func reset() -> void:
	_since_thud = INF
	_since_jump = INF


func _physics_process(delta: float) -> void:
	if _player == null:
		_player = GameManager.get_player()
		_player.jumped.connect(_on_jumped)
	if maxf(_since_thud, _since_jump) <= grace:
		_throw()
	_since_thud += delta
	_since_jump += delta
	queue_redraw()


func _on_jumped() -> void:
	var off := (_player.global_position - global_position).abs()
	if off.x <= width * 0.5 + OVERHANG and off.y < 24.0:
		_since_jump = 0.0
		_took_off = _player.global_position.y


# the same height for one who jumped a moment too early
func _throw() -> void:
	_since_jump = INF
	var risen := _took_off - _player.global_position.y
	var up := sqrt(maxf(throws * throws - 2.0 * _player.get_gravity().y * risen, 0.0))
	threw.emit()
	_player.launch(Vector2(_player.velocity.x, -up))


func _draw() -> void:
	for i in STONES:
		var speed := hop * (0.72 + 0.28 * absf(sin(i * 2.4)))
		var up := maxf(speed * _since_thud - 490.0 * _since_thud * _since_thud, 0.0) if _since_thud < 1.0 else 0.0
		var size := 0.22 + 0.2 * absf(sin(i * 3.7))
		draw_set_transform(Vector2((i + 0.5) / STONES * width - width * 0.5, -up - 9.0 * size), i * 1.9 + up * 0.05, Vector2.ONE * size)
		draw_texture(ART, ART.get_size() * -0.5)
