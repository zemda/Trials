class_name Cog
extends Node2D

const KIT_KEY: StringName = &"cog_axle"
const WHEEL: PackedScene = preload("res://nodes/environment/world/cog/cog_wheel.tscn")
const PLATFORM: PackedScene = preload("res://nodes/environment/world/cog/cog_platform.tscn")
const CHAIN_MOUNT := preload("res://nodes/environment/shared/master_chain/mount/ChainMount.tscn")
const AXLE: Texture2D = preload("res://assets/sprites/world/cog/cog_axle.svg")
const SPOKE_COLOR := Color(0.16, 0.13, 0.08)
## what sticks out past the radius, teeth or platforms
const RIM := 8.0

## distance from the axle to the rim, or to the platforms when ferris
@export_range(16.0, 200.0) var radius: float = 48.0
## teeth around the rim of a rigid cog
@export_range(3, 24) var teeth: int = 8
## degrees per second, negative turns the other way
@export_range(-360.0, 360.0) var deg_per_s: float = 60.0
## platforms that stay upright and circle the axle instead of a toothed wheel
@export var ferris: bool = false
## upright platforms when ferris
@export_range(2, 8) var platforms: int = 3
@export_range(0.0, 360.0) var start_deg: float = 0.0
## hangs from the block above on a rod, or from its own holder over the rim
@export var hung: bool = false

var _ticks := 0
var _parts: Array[Node2D] = []


func _ready() -> void:
	add_to_group("cogs")
	if ferris:
		for i in platforms:
			var platform: CogPlatform = PLATFORM.instantiate()
			_parts.append(platform)
			add_child(platform)
		var axle := Sprite2D.new()
		axle.texture = MapKit.texture_for(self, KIT_KEY, AXLE)
		axle.z_index = 2
		add_child(axle)
	else:
		var wheel: CogWheel = WHEEL.instantiate()
		_parts.append(wheel)
		add_child(wheel)
		wheel.build(radius, teeth)
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	if hung:
		var mount := CHAIN_MOUNT.instantiate() as ChainMount
		mount.holder_drop += radius + RIM
		add_child(mount)
	_pose()


func _physics_process(_delta: float) -> void:
	_ticks += 1
	_pose()


func angle() -> float:
	return deg_to_rad(start_deg + deg_per_s * _ticks / Engine.physics_ticks_per_second)


func platform_position(index: int) -> Vector2:
	return Vector2.from_angle(angle() + TAU * index / platforms) * radius


func _pose() -> void:
	for i in _parts.size():
		if ferris:
			_parts[i].position = platform_position(i)
			_parts[i].reset_physics_interpolation()
		else:
			_parts[i].rotation = angle()
	queue_redraw()


func reset() -> void:
	_ticks = 0
	_pose()


func _draw() -> void:
	if not ferris:
		return
	for i in platforms:
		draw_line(Vector2.ZERO, platform_position(i), Color.BLACK, 4.0)
		draw_line(Vector2.ZERO, platform_position(i), SPOKE_COLOR, 2.0)
