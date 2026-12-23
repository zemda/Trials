class_name StoneHound
extends AnimatableBody2D

const LOOK := &"look"
const EYES := &"eyes"
## how it hangs on the edge of a step
const UPRIGHT := deg_to_rad(70.0)
const LIFT := 14.0

## px from its place, to the side it faces
@export var jaws := Rect2(16.0, -6.0, 16.0, 36.0)

## px of the wire it has gone
var along := 0.0
## 1 held by his look, 0 it goes
var held := 1.0
## the side it runs to
var heading := 1.0

@onready var _art: Sprite2D = $Art
@onready var _shape: CollisionShape2D = $Shape
@onready var _dust: CPUParticles2D = $Dust
@onready var _grind: StoneGrind = $Grind


func put(at: Vector2, to: float, there: bool, carrying: bool) -> void:
	position = at
	if to != 0.0:
		heading = signf(to)
	_art.scale.x = heading
	visible = there
	if _shape.disabled == carrying:
		_shape.set_deferred(&"disabled", not carrying)


func fade(share: float) -> void:
	_art.modulate.a = clampf(share, 0.0, 1.0)


func climb(share: float) -> void:
	_art.rotation = -UPRIGHT * share * heading
	_art.position.y = -LIFT * share


func follow(pace: float) -> void:
	_art.position.x = PlayerGaze.shiver(held)
	_dust.emitting = pace > 0.0
	_grind.follow(pace)


func shake_off() -> void:
	_art.position.x = 1.5 * signf(sin(along * 0.6))
	_dust.emitting = true


func light(eyes: Vector2, seen: bool) -> void:
	_art.set_instance_shader_parameter(LOOK, 1.0 if seen else held)
	_art.set_instance_shader_parameter(EYES, eyes)


func carries(player: Player) -> bool:
	var size := (_shape.shape as RectangleShape2D).size
	var top := _shape.global_position.y - size.y * 0.5
	var body := player.body_rect()
	return visible and player.velocity.y >= 0.0 and absf(body.end.y - top) < 3.0 \
			and body.end.x > global_position.x - size.x * 0.5 and body.position.x < global_position.x + size.x * 0.5


func bites(body: Rect2) -> bool:
	var reach := Rect2(jaws.position * Vector2(heading, 1.0), jaws.size * Vector2(heading, 1.0)).abs()
	# who comes down on its back is carried
	return visible and body.end.y > global_position.y + 4.0 and body.intersects(Rect2(global_position + reach.position, reach.size))


func hush() -> void:
	held = 1.0
	_art.position.x = 0.0
	_dust.emitting = false
	_grind.hush()
	reset_physics_interpolation()
