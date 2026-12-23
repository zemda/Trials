class_name BillRow
extends Node2D

@export var bill: PackedScene
## px from one to the next, as in the light on the wall
@export var every := 72.0

var _bills: Array[Bill] = []
var _power := PackedFloat32Array()
var _light := material as ShaderMaterial


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	_light.set_shader_parameter(&"every", every)
	_light.set_shader_parameter(&"first", global_position)
	for level in LevelCatalog.levels:
		var hung: Bill = bill.instantiate()
		hung.position.x = every * _bills.size()
		add_child(hung)
		hung.announce(level)
		_bills.append(hung)
	_power.resize(_bills.size())


func reset() -> void:
	for hung in _bills:
		hung.reset()
	_power.fill(0.0)
	_light.set_shader_parameter(&"power", _power)


func _physics_process(_delta: float) -> void:
	var here := roundi((GameManager.get_player().global_position.x - global_position.x) / every)
	if here >= 0 and here < _bills.size():
		_bills[here].light()


func _process(delta: float) -> void:
	var changes := false
	for i in _bills.size():
		if _bills[i].warm(delta):
			_power[i] = _bills[i].power
			changes = true
	if changes:
		_light.set_shader_parameter(&"power", _power)
