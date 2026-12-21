class_name Quiller
extends Enemy

const KIT_KEY: StringName = &"quiller"
const SHIELD_KIT_KEY: StringName = &"quiller_shield"
const FRAME_SIZE := Vector2i(12, 14)
const MUZZLE := Vector2(0.0, -14.0)
const IDLE_FRAMES := 2
const AIM_FRAME := 2

@export var bolt_scene: PackedScene
@export_range(0.1, 2.0) var aim_time: float = 0.6
## the last stretch of the aim in which the line is shown and the direction no longer follows the player
@export_range(0.05, 1.0) var lock_time: float = 0.2
@export_range(60.0, 1000.0) var bolt_speed: float = 340.0
@export_range(0.2, 5.0) var reload_time: float = 1.6
@export_range(32.0, 600.0) var sight_range: float = 260.0
## a shot a ward turns back is lost on it
@export var shielded: bool = false

var aim_direction := Vector2.RIGHT

@onready var cue: WindupCue = $Cue
@onready var aim_line: QuillerAimLine = $AimLine
@onready var _shield: Sprite2D = $Shield


func _ready() -> void:
	super._ready()
	stay_in_place = true
	sprite.sprite_frames = _frames()
	sprite.play(&"idle")
	_shield.texture = MapKit.texture_for(self, SHIELD_KIT_KEY, _shield.texture)
	_shield.visible = shielded


func shot_down() -> void:
	if not shielded:
		queue_free()


func muzzle() -> Vector2:
	return global_position + MUZZLE


func sees_target() -> bool:
	var player := get_player()
	return player != null and vision.sees_player and global_position.distance_to(player.global_position) <= sight_range


func face(point: Vector2) -> void:
	sprite.flip_h = point.x < global_position.x
	_shield.flip_h = sprite.flip_h


func ticks_of(seconds: float) -> int:
	return maxi(1, roundi(seconds * Engine.physics_ticks_per_second))


func fire_bolt() -> void:
	var bolt: Projectile = bolt_scene.instantiate()
	get_tree().current_scene.add_child(bolt)
	bolt.global_position = muzzle()
	bolt.reset_physics_interpolation()
	bolt.launch_straight(aim_direction, bolt_speed, muzzle())


func _frames() -> SpriteFrames:
	var sheet := MapKit.texture_for(self, KIT_KEY, preload("res://assets/sprites/enemy/quiller/quiller.svg"))
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	frames.add_animation(&"idle")
	frames.set_animation_speed(&"idle", 1.5)
	for i in IDLE_FRAMES:
		frames.add_frame(&"idle", _cell(sheet, i))
	frames.add_animation(&"aim")
	frames.add_frame(&"aim", _cell(sheet, AIM_FRAME))
	return frames


func _cell(sheet: Texture2D, index: int) -> AtlasTexture:
	var cell := AtlasTexture.new()
	cell.atlas = sheet
	cell.region = Rect2(Vector2(FRAME_SIZE.x * index, 0), Vector2(FRAME_SIZE))
	return cell
