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
		var one: Bill = bill.instantiate()
		one.position.x = every * _bills.size()
		add_child(one)
		one.announce(level)
		_bills.append(one)
	_power.resize(_bills.size())


func hung() -> Array[Bill]:
	return _bills


func reset() -> void:
	for one in _bills:
		one.reset()
	_power.fill(0.0)
	_shine()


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
		_shine()


func _shine() -> void:
	_light.set_shader_parameter(&"power", _power)
	UnderBoards.tell(get_tree(), "power", _power)
