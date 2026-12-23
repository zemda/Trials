class_name LastHouses
extends Node

@export var chapel: Chapel
## they come up on land, kneel and put out their light
@export var houses: Array[WalkingHouse] = []
## where each one kneels, px behind the play plane
@export var rows := PackedFloat32Array()
## the light each throws on the turf before it
@export var glows: Array[CanvasItem] = []
@export var apart := 0.35
## seconds until the fog has let one go
@export var clears := 1.4

var _call := BellWave.Call.new()
var _since := -1.0


func _init() -> void:
	add_to_group(LevelManager.RESETS)


func _ready() -> void:
	_call.reach = INF
	chapel.kneels.connect(func() -> void: _since = 0.0)
	reset()


func reset() -> void:
	_since = -1.0
	for house in houses:
		house.hide()
		house.modulate.a = 0.0
	for glow in glows:
		glow.modulate.a = 0.0


func _physics_process(delta: float) -> void:
	for house in houses:
		house.set_physics_process(chapel.count() == Chapel.GONE)
	if _since < 0.0:
		return
	var was := _since
	_since += delta
	for i in houses.size():
		var starts := apart * i
		houses[i].modulate.a = smoothstep(starts, starts + clears, _since)
		if was <= starts and _since > starts:
			houses[i].show()
			_call.row = rows[i]
			houses[i].ring_passes(Vector2(houses[i].at.x, 0.0), 0.0, INF, _call)
		elif houses[i].visible and absf(houses[i].at.y - rows[i]) < WalkingHouse.HERE:
			houses[i].kneel()
		glows[i].modulate.a = houses[i].shines() * minf(rows[i] / houses[i].at.y, 1.0)
