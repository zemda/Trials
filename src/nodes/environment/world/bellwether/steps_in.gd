class_name StepsIn
extends Node2D
## a big house comes into his row: its windows pass over him, then the water runs out from under it and the piers rattle

const WET := Color(0.72, 0.8, 0.78)
## how far the water runs and how long after the first each swell follows
const RUNS := 900.0
const LATE: Array[float] = [0.0, 0.16, 0.34]
## a swell from its crest back, px behind, how bright, how wide
const BANDS: Array[Vector3] = [Vector3(0.0, 0.8, 2.0), Vector3(5.0, 0.34, 5.0), Vector3(16.0, 0.17, 9.0), Vector3(34.0, 0.08, 12.0)]
const HEARD := 1800.0
## px behind his row from which its light finds him, and where its foot comes down
const FINDS := 170.0
const LANDS := 24.0
## px from its middle that its light goes
const LIGHTS := 330.0
const SHARE_OF_LIGHT := 2.2
## how far the light wanders over him, from right to left
const WANDERS := Vector2(34.0, -34.0)
## that many windows
const WINDOWS := 2.0
const LASTS := 2.2
## px, times a second and s
const RATTLES := Vector3(3.0, 11.0, 0.9)
## the planes with the piles of the piers
const PILES := &"rattling_piles"
const SHAKES := Vector2(5.0, 0.55)

@export var house: WalkingHouse

var _was := 0.0
var _since := INF
var _shaken := 0.0

@onready var _light: Sprite2D = $Light
@onready var _sound := SoundCue.under(self, HEARD)


func _init() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	reset()


func reset() -> void:
	_was = house.at.y
	_rest()


func _rest() -> void:
	_since = INF
	_light.visible = false
	queue_redraw()
	_shake_to(0.0)


func _physics_process(delta: float) -> void:
	var now := house.at.y
	if now < _was:
		_shine(1.0 - now / FINDS)
	elif _light.visible:
		_light.visible = false
	if _was > LANDS and now <= LANDS:
		_land()
	_was = now
	if is_inf(_since):
		return
	_since += delta
	queue_redraw()
	_rattle()
	if _since > LASTS:
		_rest()


func _shine(share: float) -> void:
	var him := GameManager.get_player().body_rect().get_center()
	_light.visible = share > 0.0 and absf(him.x - house.at.x) < LIGHTS
	if not _light.visible:
		return
	var window := fposmod(share * WINDOWS, 1.0)
	_light.global_position = him + Vector2(lerpf(WANDERS.x, WANDERS.y, window), 4.0)
	_light.modulate.a = SHARE_OF_LIGHT * sin(window * PI)
	_light.reset_physics_interpolation()


func _land() -> void:
	_since = 0.0
	_sound.say(&"stomp")
	GameManager.get_player().camera.shake(SHAKES.x, SHAKES.y)


func _rattle() -> void:
	var left := maxf(1.0 - _since / RATTLES.z, 0.0)
	_shake_to(RATTLES.x * left * left * sin(_since * TAU * RATTLES.y))


func _shake_to(off: float) -> void:
	if off == _shaken:
		return
	for pile: WaterProp in get_tree().get_nodes_in_group(PILES):
		pile.water += off - _shaken
		pile.queue_redraw()
	_shaken = off


func _draw() -> void:
	if is_inf(_since):
		return
	draw_set_transform_matrix(global_transform.affine_inverse())
	var center := DepthPlane.view_center(get_viewport())
	for late in LATE:
		var age := _since / LASTS - late
		if age > 0.0 and age < 1.0:
			var fades := (1.0 - age) * (1.0 - age)
			var size := lerpf(90.0, RUNS, sqrt(age))
			for back in BANDS:
				WaterRing.draw(self, center, global_position.y, house.at, size - back.x, Color(WET, back.y * fades), 1.0, back.z)
