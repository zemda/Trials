class_name VatChain
extends Node2D
## he is wound from vat to vat: each shoots up higher than the one before. All of them in their order open what is on the channel, he may slide past the end of the last thread and walk over that vat

const SHAKES: Array[float] = [1.0, 2.0, 4.0]

@export var channel := ""
## Colour and glyph index, -1 derives them from the channel
@export var symbol := -1
@export var vats: Array[DyeVat] = []
## seconds from one to the next
@export var window := 1.6
## seconds it stays on
@export var holds := 2.5

var _count := 0
var _last := -1
var _way := 0
var _left := 0
var _on := false


func _init() -> void:
	# after the reel, before the gates
	process_physics_priority = 5
	add_to_group(SwitchTarget.TRIGGERS)
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _enter_tree() -> void:
	SwitchLink.bump()


func _exit_tree() -> void:
	SwitchLink.bump()


func _ready() -> void:
	for vat in vats:
		vat.passed.connect(_on_passed)


func is_on() -> bool:
	return _on


func snapshot_on() -> bool:
	return false


func reset() -> void:
	_end()
	for vat in vats:
		vat.reset()


func _physics_process(_delta: float) -> void:
	if _left > 0:
		_left -= 1
		if _left == 0:
			_end()


func _on_passed(vat: DyeVat, wound: bool) -> void:
	var at := vats.find(vat)
	var way := signi(at - _last)
	var follows := _left > 0 and absi(at - _last) == 1 and (_count == 1 or way == _way)
	if not wound and not (follows and _count == vats.size() - 1):
		return
	if not follows:
		_end()
	_count += 1
	_last = at
	_way = way
	_on = _count == vats.size() and at == vats.size() - 1
	_left = roundi((holds if _on else window) * Engine.physics_ticks_per_second)
	vat.shoot(_count)
	GameManager.get_player().camera.shake(SHAKES[_count - 1], 0.3)


func _end() -> void:
	_count = 0
	_left = 0
	_on = false
	for vat in vats:
		vat.dim()
