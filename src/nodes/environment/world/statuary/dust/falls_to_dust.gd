class_name FallsToDust
extends Node2D
## Whatever stands in here, of stone or not, lets go from the top down and is a heap of light dust. Its place is the foot.

signal began
signal gone

const DISSOLVE: ShaderMaterial = preload("res://assets/shaders/stone/dissolve.tres")
const FRONT := &"front"
const NEVER := 100000.0

## from the foot
@export var size := Vector2(28.0, 52.0)
@export_range(0.1, 6.0, 0.1) var takes := 1.4
## lets go by itself once he is that many px past it to the right, 0 only when told
@export var when_past := 0.0
## but not before he looks back at it for so many s, 0 at once
@export_range(0.0, 3.0, 0.1) var when_looked_at := 0.0
## which of its poses the figure stands in
@export_range(0, 4) var pose := 0
## what stands in its place then, nobody meets it before, a way out for one
@export var behind: NodePath

@export_storage var is_dust := false

var _front := NEVER
var _player: Player
var _looked := 0.0

@onready var _dust: CPUParticles2D = $Dust
@onready var _sound: AudioStreamPlayer2D = $Sound


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)


func _ready() -> void:
	_player = GameManager.get_player()
	var art := get_node_or_null(^"Art") as Sprite2D
	if art != null:
		art.frame = pose
	reset()


func _physics_process(delta: float) -> void:
	if _player.is_dead or _player.global_position.x < global_position.x + when_past:
		return
	if when_looked_at > 0.0:
		_looked = _looked + delta if PlayerGaze.of(self).side < 0 else 0.0
	if _looked >= when_looked_at:
		let_go()


func _process(delta: float) -> void:
	_front += size.y / takes * delta
	set_instance_shader_parameter(FRONT, global_position.y + _front)
	_dust.position.y = minf(_front, 0.0)
	if _front >= 0.0:
		_dust.emitting = false
	if _front >= 12.0:
		_stand(false)
		gone.emit()


func let_go() -> void:
	if is_dust:
		return
	is_dust = true
	set_physics_process(false)
	_front = -size.y
	_as_one(true)
	_dust.amount = clampi(roundi(size.x * size.y / 24.0), 24, 400)
	_dust.emission_rect_extents = Vector2(size.x * 0.4, 3.0)
	_dust.emitting = true
	_sound.play()
	set_process(true)
	began.emit()


func reset() -> void:
	_dust.emitting = false
	_front = NEVER
	_looked = 0.0
	_stand(not is_dust)
	set_physics_process(when_past > 0.0 and not is_dust)


func _stand(on: bool) -> void:
	set_process(false)
	_as_one(false)
	for part in _parts():
		(part as CanvasItem).visible = on
		part.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	var next := get_node_or_null(behind) as Node2D
	if next != null:
		next.visible = not on
		next.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


func _parts() -> Array[Node]:
	return get_children().filter(func(part: Node) -> bool: return part is CanvasItem and part != _dust)


# only while it falls, the copy of the screen costs
func _as_one(on: bool) -> void:
	material = DISSOLVE if on else null
	RenderingServer.canvas_item_set_canvas_group_mode(get_canvas_item(), RenderingServer.CANVAS_GROUP_MODE_TRANSPARENT if on else RenderingServer.CANVAS_GROUP_MODE_DISABLED, 8.0, true, 8.0, false)
	if not on:
		# the group leaves a white sheet behind
		RenderingServer.canvas_item_clear(get_canvas_item())
