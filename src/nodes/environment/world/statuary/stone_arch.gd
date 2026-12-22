class_name StoneArch
extends Node2D

@export var figure: PackedScene
@export_range(1, 8) var count := 3
## s it has to stay unseen for each of them, a glance starts that anew
@export var every := 0.8
## px to the left and right of the arch that they go to
@export var leash := Vector2(400.0, 400.0)
## local px, he has to be in it or nobody comes
@export var beat := Rect2(-640.0, -256.0, 1280.0, 512.0)

var _gaze: PlayerGaze
var _player: Player
var _waiting: Array[StoneFigure] = []
var _out := 0
var _dark := 0.0

@onready var _shadow: Sprite2D = $Shadow
@onready var _dust: CPUParticles2D = $Dust
@onready var _feet: AudioStreamPlayer2D = $Feet


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	process_physics_priority = -25


func _ready() -> void:
	_gaze = PlayerGaze.of(self)
	_player = GameManager.get_player()
	for i in count:
		_waiting.append(_prepare())
	# a lit one, the dark of his back takes enough of it
	_shadow.set_instance_shader_parameter(&"look", 1.0)
	reset()


# those still inside are in no tree to be freed with
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for one in _waiting:
			if is_instance_valid(one) and not one.is_inside_tree():
				one.free()


func _physics_process(delta: float) -> void:
	if _out == count:
		return
	var unseen := not _gaze.sees(global_position) and beat.has_point(to_local(_player.body_rect().get_center()))
	_dark = _dark + delta if unseen else 0.0
	# whole ticks, however they add up
	if _dark > every - delta * 0.5:
		_let_out()
	_show_coming()


func reset() -> void:
	for one in _waiting:
		if one.get_parent() == self:
			# a death can come while the physics server is busy
			remove_child.call_deferred(one)
	_out = 0
	_dark = 0.0
	_show_coming()


func _prepare() -> StoneFigure:
	var one := figure.instantiate() as StoneFigure
	one.wakes = -INF
	one.plinth = 0.0
	one.getting_up = 0.01
	one.leash = leash
	(one.get_node(^"Plinth") as CanvasItem).hide()
	return one


func _let_out() -> void:
	var one := _waiting[_out]
	var again := one.is_node_ready()
	add_child(one)
	if again:
		one.reset()
	_out += 1
	_dark = 0.0
	_dust.restart()
	_feet.play()


func _show_coming() -> void:
	var near := _dark / every
	_shadow.visible = near > 0.0
	if _shadow.visible:
		_shadow.set_instance_shader_parameter(&"there", near)
