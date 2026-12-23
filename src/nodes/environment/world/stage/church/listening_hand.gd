class_name ListeningHand
extends Node2D
## The other hand has ears. Where the church tolls it strikes, and what is left there is boards.

## of the light in its door, z towards the viewer
const DOOR := Vector3(0.0, -46.0, 70.0)
const DIES := 7.0

@export var hand: BoneHand
@export var church: WalkingChurch
## px beside the middle of the church in which a blow hits it
@export var hits_within := 110.0
## what the light of the church falls on
@export var lit: Array[ShaderMaterial]

var _light := 0.0

@onready var _boards: CPUParticles2D = $Boards
@onready var _crash: AudioStreamPlayer2D = $Crash
@onready var _blow: AudioStreamPlayer2D = $Blow


func _ready() -> void:
	church.tolled.connect(_on_tolled)
	church.stage.began.connect(hand.reset)
	hand.struck.connect(_on_struck)


func _process(delta: float) -> void:
	_light = lerpf(_light, church.brightness(), 1.0 - exp(-DIES * delta))
	for bone in lit:
		bone.set_shader_parameter(&"lamp_power", _light)
		if church.is_here:
			bone.set_shader_parameter(&"lamp", Vector3(church.at.x, church.global_position.y, 0.0) + DOOR)


## behind his back it takes any toll, from his old self only one where it stands
func _on_tolled() -> void:
	if hand.is_resting() and (church.is_worn or church.is_standing()):
		hand.strike(Vector2(church.at.x, church.global_position.y))


func _on_struck(at: Vector2) -> void:
	_blow.global_position = at
	_blow.play()
	if church.is_here and absf(church.at.x - at.x) < hits_within:
		_crash.global_position = at
		_crash.play()
		_boards.global_position = at + Vector2.UP * 50.0
		_boards.reset_physics_interpolation()
		_boards.restart()
		hand.hold()
		church.burst()
		church.stage.cast.start_over()
