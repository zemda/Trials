class_name GravityWell
extends ForceSource

const CORE_TEXTURE: Texture2D = preload("res://assets/sprites/world/gravity_well/well_core.svg")
const MIN_DISTANCE: float = 1.0
const RING_COUNT: int = 4
const RING_CYCLE: float = 2.4

## pull reach in px
@export var radius: float = 96.0
## px/s2 at the core, falls off linearly to nothing at the radius
@export var strength: float = 600.0
## radius of the killing core in px
@export var core_radius: float = 5.0

var _clock: float = 0.0
var _edge := Color.WHITE


func force_at(point: Vector2, _frame: int) -> Vector2:
	var offset := global_position - point
	var distance := maxf(offset.length(), MIN_DISTANCE)
	if distance >= radius:
		return Vector2.ZERO
	return offset / distance * strength * (1.0 - distance / radius)


func _ready() -> void:
	_edge = MapKit.edge_of(self)
	($Core/Sprite2D as Sprite2D).texture = $KitDress.texture(CORE_TEXTURE)
	var shape := CircleShape2D.new()
	shape.radius = core_radius
	($Core/HazardArea/CollisionShape2D as CollisionShape2D).shape = shape


func _process(delta: float) -> void:
	_clock = fposmod(_clock + delta, RING_CYCLE)
	queue_redraw()


func _draw() -> void:
	for i in RING_COUNT:
		var phase := fposmod(_clock / RING_CYCLE + float(i) / RING_COUNT, 1.0)
		var ring := radius * (1.0 - phase)
		var color := _edge
		color.a = sin(phase * PI) * 0.45
		draw_arc(Vector2.ZERO, ring, 0.0, TAU, 48, color, 1.0)
	var edge := _edge
	edge.a = 0.12
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, edge, 1.0)
