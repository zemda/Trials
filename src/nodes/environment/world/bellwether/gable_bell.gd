class_name GableBell
extends Bell

const LAYER := 16
# s the hook is on its way, half of it, so what he aims at is what he hits
const TRAILS := 0.11
const HOOK := 800.0
const MOUTH := 22.0
# s between two swings, speed, light on top, light lost in 1 s
const COAXES := 1.1
const NOD := 3.4
const GLINT := 1.6
const FADES := 2.4

@export var house: WalkingHouse
## px the house turns back for who strikes it from outside, 0 when it does not
@export var comes_back := 0.0
## px he has to stand beneath it to be coaxed: it swings and glints, 0 never
@export var coaxes_below := 0.0

var _nods_in := 0.0
var _glint := 0.0

@onready var _mouth: CollisionShape2D = $CollisionShape2D


func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(_show)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_show)


# the hook has to meet it or miss it also while nobody looks
func _sleeps_unseen() -> bool:
	return false


func _physics_process(delta: float) -> void:
	super(delta)
	collision_layer = LAYER if house.is_here() else 0
	if comes_back > 0.0:
		_reach_back()
	else:
		_mouth.position.x = -house.velocity.x * TRAILS
	if coaxes_below > 0.0:
		_coax(delta)


func hit_by_hook() -> void:
	if _is_heard():
		_push(PUSH)
		_wave.ring(0.0, false)
		rang.emit()
	else:
		_push(DULL)
		house.flicker()
		muffled.emit()


func _coax(delta: float) -> void:
	var player := GameManager.get_player()
	var is_beneath := player != null and not player.is_dead and player.is_on_floor() \
			and player.global_position.y > global_position.y + coaxes_below
	_nods_in = maxf(_nods_in - delta, 0.0)
	if is_beneath and _nods_in == 0.0:
		_nods_in = COAXES
		_glint = GLINT
		_swing.velocity += NOD
	if _glint > 0.0:
		_glint = maxf(_glint - FADES * delta, 0.0)
		_body.modulate = Color.WHITE * (1.0 + _glint)


# from far off the house walks on while the hook flies, so its mouth goes from where he aimed to where it is
func _reach_back() -> void:
	var player := GameManager.get_player()
	if player == null:
		return
	var lag := house.velocity.x * global_position.distance_to(player.global_position) / HOOK
	_mouth.position.x = -lag * 0.5
	(_mouth.shape as CircleShape2D).radius = MOUTH + absf(lag) * 0.5


func _is_heard() -> bool:
	if WalkingHouse.mount() == house:
		return house.cross()
	if comes_back > 0.0:
		house.bolt(house.at.x - comes_back)
	return comes_back > 0.0


func _show() -> void:
	visible = house.is_seen()
	if visible:
		HouseRows.show_at(self, house.on_picture(position))
