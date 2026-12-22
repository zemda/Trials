class_name Splinters
extends Node2D
## what is left of a piece that has burst, it flies on the room's time and back together again

const LIFE := 0.9
const FADE := 0.4
const THROW := Vector2(170.0, 130.0)
const FALL := 620.0
const SPIN := 7.0
## spread evenly however many there are
const SPREAD := Vector2(0.754878, 0.569840)
## px² of the piece for every one of them
const AREA := 420.0
const MOST := 28

@export var texture: Texture2D
## px/s that carry all of it off
@export var drift := Vector2.ZERO

var _half := Vector2.ZERO
var _from := 0
var _chips: Array[Sprite2D] = []
var _clock: RoomClock


func _ready() -> void:
	hide()
	_clock = RoomClock.around(self)
	_clock.moved.connect(_on_moved)


func fit(extent: Vector2) -> void:
	_half = extent / 2.0
	for i in clampi(roundi(extent.x * extent.y / AREA), 6, MOST):
		var chip := Sprite2D.new()
		chip.texture = texture
		chip.flip_h = i % 2 == 0
		chip.scale = Vector2.ONE * (1 + i % 3 % 2)
		add_child.call_deferred(chip)
		_chips.append(chip)


func stand(whole: bool) -> void:
	visible = not whole
	if visible:
		_from = _clock.ticks
		_clock.run_until(_from + ceili(LIFE * Engine.physics_ticks_per_second))


func _on_moved(ticks: int) -> void:
	if not visible:
		return
	var age := RoomClock.seconds(ticks - _from)
	modulate.a = clampf((LIFE - age) / FADE, 0.0, 1.0)
	for i in _chips.size():
		var from := (SPREAD * (i + 1)).posmod(1.0) * 2.0 - Vector2.ONE
		_chips[i].position = from * _half + (from * THROW + drift + Vector2(0.0, FALL * age / 2.0 - THROW.y)) * age
		_chips[i].rotation = from.x * SPIN * age
