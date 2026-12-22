class_name OwnHeart
extends Heartbeat
## a heart that listens to his, bar by bar, and one day beats by itself

## px, where he has to be
@export var hall := Vector2(480, 320)
## knot of the vein on which it falls in, once a whole bar has gone round since he came
@export var knot := 13
## what lets go for good
@export var ring: MuscleRing
@export var rumble := 5.0

var _bars := 0
var _woke := false

@onready var _vein := Vein.of(self)


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	super()
	_vein.moved.connect(_on_moved)
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	age += delta
	if age >= SLACK:
		ring.held = true
		set_physics_process(false)


func reset() -> void:
	super()
	_bars = 0
	_woke = false
	ring.held = false
	MusicLead.of(self).second = true
	set_physics_process(false)


func _on_moved() -> void:
	if _woke or not Rect2(global_position - hall * 0.5, hall).has_point(_player.global_position):
		return
	if _vein.light == 0:
		_bars += 1
	elif _vein.light == knot and _bars > 0:
		_woke = true
		_beat()
		_player.camera.shake(rumble, SLACK)
		# the drum it kept back falls in
		MusicLead.of(self).second = false
		set_physics_process(true)
