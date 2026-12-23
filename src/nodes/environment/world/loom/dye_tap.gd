class_name DyeTap
extends Node2D
## a tap that holds one drop over a vat: a plate or somebody in the zone lets it go, then the dye comes

@export var plate: SwitchPlate
@export var zone: Area2D
@export var tide: Tide
## seconds the drop falls before the dye rises
@export var delay := 0.5
## px the drop falls
@export var drop := 240.0

var _left := 0
var _total := 1
var _again := false
var _hangs := 0.0

@onready var _drop: Node2D = $Drop


func _ready() -> void:
	_hangs = _drop.position.y
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	if plate:
		plate.changed.connect(_on_plate)
	if zone:
		zone.body_entered.connect(_on_zone)
	set_physics_process(false)


func reset() -> void:
	_left = 0
	_again = plate != null
	set_physics_process(true)
	_show()


func _on_zone(body: Node2D) -> void:
	if body is Player and not body.is_dead:
		_on_plate(true)


func _on_plate(on: bool) -> void:
	if not on or _left > 0 or tide.is_running():
		return
	_total = maxi(roundi(delay * Engine.physics_ticks_per_second), 1)
	_left = _total
	($Cue as SoundCue).say(&"tap")
	set_physics_process(true)
	_show()


func _physics_process(_delta: float) -> void:
	# a flag keeps the plate down, its vat fills again
	if _again:
		_again = false
		if plate.is_on():
			_on_plate(true)
	if _left > 0:
		_left -= 1
		_show()
		if _left == 0:
			($Cue as SoundCue).say_at(_drop.global_position, &"drop")
			tide.start()
	set_physics_process(_left > 0)


func _show() -> void:
	_drop.visible = _left > 0 or not tide.is_running()
	var share := 0.0 if _left == 0 else 1.0 - float(_left) / _total
	_drop.position.y = _hangs + drop * share * share
	if share == 0.0:
		_drop.reset_physics_interpolation()
