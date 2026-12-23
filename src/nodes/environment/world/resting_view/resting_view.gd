class_name RestingView
extends Node2D

# share of the picture and px that it goes in a second, to another place in it and higher
const PANS := 0.25
const RISES := 60.0

@export var between := Vector2.ZERO
## left edge of the picture it rests on, no change when nan
@export var left := 0.0
## how far up the picture may go in there, no change when nan
@export var top := NAN
## the same for the lower edge, which lifts the picture over him
@export var bottom := NAN
## once he is past x of this the left edge is its y, off when zero
@export var further := Vector2.ZERO
## once he stood past x of this the picture may go up to its y, off when zero
@export var higher := Vector2.ZERO
## px it lets the picture down, softly, once `look_down` was called and until he comes back to life
@export var looks_down := 0.0
@export_group("Leads")
## goes along with him instead of the rest
@export var leads_him := false
## the same with a house at speed, so his steps on it do not shake the picture
@export var leads: Node2D
## where he is in the picture then, from the left
@export_range(0.1, 0.5, 0.01) var place := 0.25
## px over him that stay in the picture between these two, elsewhere it lies on its bottom limit
@export var headroom := 0.0
@export var rises_between := Vector2.ZERO
## x from, x to, and where he is in the picture there instead
@export var places: Array[Vector3] = []
## x from, x to, and px the picture lies higher there while he is not low down
@export var raises: Array[Vector3] = []

const LOOKS := 2.0

var _holds := false
# where he last stood
var _stood := 0.0
var _aloft := 0.0
# after a respawn it is there at once
var _back := true
var _place := 0.0
var _raised := 0.0
var _looks := false
var _looked := 0.0


func _ready() -> void:
	add_to_group(LevelManager.RESETS)


# the picture stays as it is while he dies in it
func reset() -> void:
	_back = true
	_looks = false
	_looked = 0.0
	var player := GameManager.get_player()
	_stood = player.global_position.x
	if _is_inside() and not _goes_along():
		player.camera.limits.claim(self, _edges())
	else:
		player.camera.limits.forget(self)


func look_down() -> void:
	_looks = true


func _physics_process(delta: float) -> void:
	var player := GameManager.get_player()
	if player == null or player.is_dead:
		return
	var camera := player.camera
	_aloft = 0.0 if player.is_on_floor() else _aloft + delta
	if _back or camera.may_go(_aloft):
		_stood = player.global_position.x
	if _goes_along():
		_pan(player, INF if _back else delta)
		_lead(player, _is_inside())
	elif _is_inside():
		if _looks:
			_looked = lerpf(_looked, looks_down, 1.0 - exp(-LOOKS * delta))
		camera.limits.claim(self, _edges())
	else:
		camera.limits.drop(self)
	_back = false


func _goes_along() -> bool:
	return leads_him or leads != null


func _is_inside() -> bool:
	return _stood > between.x and _stood < between.y


func _edges() -> Vector4:
	var from := further.y if further != Vector2.ZERO and _stood > further.x else left
	var up := higher.y if higher != Vector2.ZERO and _stood > higher.x else top
	return Vector4(_asked(from), _asked(up + _looked), CameraLimits.NONE, _asked(bottom + _looked))


func _asked(at: float) -> float:
	return CameraLimits.NONE if is_nan(at) else roundf(at)


func _pan(player: Player, delta: float) -> void:
	var x := player.global_position.x
	var low := player.global_position.y > _lies(player.camera)
	_place = move_toward(_place, _there(places, x, place), PANS * delta)
	_raised = move_toward(_raised, 0.0 if low else _there(raises, x, 0.0), RISES * delta)


func _there(stretches: Array[Vector3], x: float, elsewhere: float) -> float:
	for stretch in stretches:
		if x > stretch.x and x < stretch.y:
			return stretch.z
	return elsewhere


func _lies(camera: PlayerCamera) -> float:
	return camera.limits.edge(SIDE_BOTTOM) - camera.half_view().y


func _lead(player: Player, inside: bool) -> void:
	var camera := player.camera
	if inside:
		var x := player.global_position.x if leads == null else leads.global_position.x
		var at := Vector2(x + camera.half_view().x * (1.0 - 2.0 * _place), _height(player))
		if _holds and not _back:
			camera.rest_on(at)
		else:
			camera.pan_to(at)
	elif _holds:
		camera.pan_back()
	_holds = inside


func _height(player: Player) -> float:
	var camera := player.camera
	if headroom <= 0.0:
		return camera.get_screen_center_position().y
	var half := camera.half_view().y
	var lies := _lies(camera) - _raised
	var at := player.global_position
	if at.x < rises_between.x or at.x > rises_between.y:
		return lies
	return clampf(at.y - headroom + half, minf(camera.limits.edge(SIDE_TOP) + half, lies), lies)
