extends Area2D

const ELECTRIC := preload("res://assets/shaders/electric_ring.gdshader")
const BALL := preload("res://assets/shaders/center_ball.gdshader")

@export_category("Teleport Settings")
@export_range(0.0, 1.0) var correct_chance: float = 0.75
@export_range(0.1, 100.0) var fade_time: float = 0.5

@export_category("Visual Settings")
@export_range(0.5, 10.0) var scale_factor: float = 1.0
@export var portal_color: Color = Color(0.5, 0.2, 1.0, 1.0)
@export var color_good: Color = Color(0.3, 1.0, 0.3, 1.0)
@export var color_bad: Color = Color(1.0, 0.3, 0.3, 1.0)
@export_range(1.0, 10.0) var electric_intensity: float = 1.0

var correct_destination: Vector2 = Vector2.ZERO
var fallback_destination: Vector2 = Vector2.ZERO

var _is_teleporting: bool = false
var _ring: ShaderMaterial


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	correct_destination = $HappyPath.global_position
	fallback_destination = $SadPath.global_position
	add_child(PortalVisual.glow(180.0 * scale_factor, portal_color, 0.5))
	var ring := _electric_ring(portal_color)
	_ring = ring.material
	add_child(ring)
	add_child(PortalVisual.square("ElectricBall", 60.0 * scale_factor, portal_color.lightened(0.3), 1, BALL,
			{"color": portal_color.lightened(0.3), "pulse_speed": 2.0}))
	add_child(_particles(portal_color))
	_add_frame()


func _add_frame() -> void:
	var kit := MapKit.of(self)
	if kit == null or not kit.has(MapKit.TELEPORT_FRAME):
		return
	var frame := Sprite2D.new()
	frame.texture = kit.textures[MapKit.TELEPORT_FRAME]
	frame.scale = Vector2.ONE * scale_factor
	add_child(frame)


func _process(_delta: float) -> void:
	_ring.set_shader_parameter("time_scale", 1.0 + 0.2 * sin(Time.get_ticks_msec() / 1000.0))


func _on_body_entered(body: Node2D) -> void:
	if _is_teleporting or not body is Player:
		return
	_is_teleporting = true
	GameManager.disable_player_input()
	_let_go(body)
	_teleport(body)


func _let_go(player: Player) -> void:
	player.get_node("GrapplingHook").cleanup_current_hook()
	if player.fsm.current_state.state_name == &"SWINGING":
		player.fsm.change_state_to(player.fsm.states["JUMP"])


func _teleport(player: Player) -> void:
	var lucky := randf() < correct_chance
	var target := correct_destination if lucky else fallback_destination
	var flash := _flash(target, color_good if lucky else color_bad)

	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(flash, "scale", Vector2.ONE, 0.1)
	tween.tween_callback(func() -> void:
		player.teleport(target)
		GameManager.enable_player_input()
	)
	tween.tween_property(flash, "scale", Vector2.ZERO, fade_time * 0.4)
	tween.tween_callback(func() -> void:
		flash.queue_free()
		_is_teleporting = false
	)


func _flash(at: Vector2, color: Color) -> Node2D:
	var flash := Node2D.new()
	flash.top_level = true
	flash.global_position = at
	flash.scale = Vector2(0.2, 0.2)
	flash.add_child(_electric_ring(color))
	flash.add_child(_particles(color))
	add_child(flash)
	flash.reset_physics_interpolation()
	return flash


func _electric_ring(color: Color) -> ColorRect:
	return PortalVisual.square("ElectricRing", 120.0 * scale_factor, color, 0, ELECTRIC, {
		"noise": PortalVisual.noise(0.05),
		"noise2": PortalVisual.noise(0.1),
		"brightness": 5.0 * electric_intensity,
		"time_scale": 1.0,
	})


func _particles(color: Color) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.name = "PortalParticles"
	particles.amount = 30
	particles.lifetime = 1.5
	particles.emitting = true
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 40.0 * scale_factor
	particles.direction = Vector2(0, -1)
	particles.spread = 180
	particles.gravity = Vector2(0, -10)
	particles.initial_velocity_min = 5
	particles.initial_velocity_max = 15
	particles.scale_amount_min = 1.0
	particles.scale_amount_max = 3.0
	particles.modulate = color
	particles.z_index = 2
	return particles
