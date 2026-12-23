class_name Shears
extends Trap
## a pair of blades as long as a table: slides out behind him and shuts, whoever is at the tips by then is out

## the upper blade lies on the table
signal shut

const TILE := 16.0
const BLADE := 8.0
## seconds it takes to slide out, it cannot cut yet
const SLIDE := 0.3
## px/s the view leads him while they shut, so he sees the tips
const LOOK := 420.0

## the way he runs, -1 to the left
@export_enum("Left:-1", "Right:1") var facing := -1
## tiles from the hinge to the tips
@export var length := 36.0
## degrees open
@export var open := 34.0
## seconds from open to shut
@export var close_time := 3.0
## tiles he is past the hinge when it comes
@export var lead := 9.0
## seconds it stays shut before it draws back
@export var hold := 0.8

@onready var _upper: Node2D = $Upper
@onready var _lower: Node2D = $Lower
@onready var _cuts: CollisionShape2D = $Upper/HazardArea/CollisionShape2D
@onready var _trigger: Area2D = $Trigger
@onready var blades: SoundLoop = $Blades
@onready var cue: SoundCue = $Blades/Cue


func _setup() -> void:
	var run := length * TILE
	var rect := RectangleShape2D.new()
	rect.size = Vector2(run, BLADE)
	_cuts.shape = rect
	_cuts.position = Vector2(facing * run / 2.0, -BLADE / 2.0)
	_grind($Upper/Steel, $Upper/Back, [Vector2(facing * run, 0.0), Vector2(facing * (run - 24.0), -BLADE), Vector2(0.0, -BLADE * 2.0)])
	_grind($Lower/Steel, $Lower/Back, [Vector2(facing * run, BLADE), Vector2(facing * (run - 24.0), BLADE * 2.0), Vector2(0.0, BLADE * 3.0)])
	blades.position.x = facing * run / 2.0
	var column := RectangleShape2D.new()
	column.size = Vector2(4.0, 16.0 * TILE)
	var shape: CollisionShape2D = $Trigger/Shape
	shape.shape = column
	_trigger.position = Vector2(facing * lead * TILE, -column.size.y / 2.0)
	_trigger.body_entered.connect(_on_entered)


## the blade and the light on its back, from the tip to the hinge
func _grind(steel: Polygon2D, back: Line2D, outline: PackedVector2Array) -> void:
	back.points = outline
	steel.polygon = outline + PackedVector2Array([Vector2(0.0, outline[0].y)])


func is_idle() -> bool:
	return fsm.current_state == fsm.state_list[fsm.states.IDLE]


## degrees it is open
func gap() -> float:
	return rad_to_deg(absf(_upper.rotation))


func _on_entered(body: Node2D) -> void:
	var player := body as Player
	if player == null or player.is_dead or not is_idle() or signf(player.velocity.x) == -facing:
		return
	set_physics_process(true)
	fsm.change_state_to(fsm.states.CLOSING)


## he came in over the shut blades
func has_him() -> bool:
	var player := GameManager.get_player()
	var way := to_local(player.global_position) * Vector2(facing, 1.0) / TILE
	return not player.is_dead and way.x > lead and way.x < length and way.y < 0.0 and way.y > -16.0


func _is_lethal() -> bool:
	return (fsm.current_state as TrapState).is_lethal()


## the open blade's box lies round him before it may cut, and a pair met that way never counts: so it is taken out
func _sync_lethal(force: bool) -> void:
	super(force)
	if _cuts.disabled == _lethal:
		_cuts.set_deferred(&"disabled", not _lethal)


func _apply_pose() -> void:
	fsm.current_state.pose()


## share of the way shut, how far it is out
func pose_blades(closed: float, out: float) -> void:
	var angle := deg_to_rad(open) * (1.0 - closed)
	_upper.rotation = -facing * angle
	_lower.rotation = facing * angle * 0.5
	_upper.scale.x = out
	_lower.scale.x = out
