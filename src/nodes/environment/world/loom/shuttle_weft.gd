class_name ShuttleWeft
extends Line2D
## The yarn a shuttle runs along. It springs tight from the lit box to the other one, behind the shuttle it sags and fades.

const PARTS := 28

@export var shuttle: Shuttle

@export_group("Look")
## seconds until it has reached the other box
@export var springs := 0.12
## px it trembles, waves on its way, times a second
@export var trembles := Vector3(2.4, 5.0, 21.0)
## px a second squared it falls behind the shuttle
@export var falls := 420.0
## seconds until it is gone behind it
@export var fades := 0.4

var _line := PackedVector2Array()
var _age := 0.0
## seconds since the shuttle left, less than none while it lies in the box
var _gone := -1.0
var _far := false


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	_line.resize(PARTS + 1)
	shuttle.warned.connect(_on_warned)
	shuttle.shot.connect(func(_from_far: bool) -> void: _gone = 0.0)
	shuttle.called_off.connect(reset)
	reset()


func reset() -> void:
	_gone = -1.0
	hide()
	set_process(false)


func _process(delta: float) -> void:
	_age += delta
	var takes := absf(shuttle.reach) / shuttle.speed
	if _gone >= 0.0:
		_gone += delta
		if _gone > takes + fades:
			reset()
			return
	_lay(takes)


func _lay(takes: float) -> void:
	var from := shuttle.reach * Shuttle.TILE if _far else 0.0
	var way := (-shuttle.reach if _far else shuttle.reach) * Shuttle.TILE * minf(_age / springs, 1.0)
	var beat := sin(TAU * trembles.z * _age) * trembles.x
	for i in PARTS + 1:
		var share := i / float(PARTS)
		var late := maxf(_gone - share * takes, 0.0)
		_line[i] = Vector2(from + way * share, -Shuttle.TILE + beat * sin(PI * trembles.y * share) + 0.5 * falls * late * late)
	points = _line
	gradient.set_offset(1, clampf((_gone - fades) / takes, 0.0, 0.998))
	gradient.set_offset(2, clampf(_gone / takes, 0.001, 0.999))
	gradient.set_color(2, Color(1.0, 1.0, 1.0, clampf(1.0 - (_gone - takes) / fades, 0.0, 1.0)))


func _on_warned(from_far: bool) -> void:
	_far = from_far
	_age = 0.0
	_gone = -1.0
	show()
	set_process(true)
