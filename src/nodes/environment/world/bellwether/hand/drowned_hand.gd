class_name DrownedHand
extends Node2D

signal fell

const THICK := 10.0
const LEAN := 0.2
# raised it leans away from us, else the hand is over the picture
const RAISED := 0.6
const FLAT := PI * 0.5
const NEAR := 640.0
const BLOW := Vector2(6.0, 0.35)

## px left and right of the elbow a ring has to start between
@export var hears := Vector2(-320.0, 320.0)
@export var length := 256.0
## from the elbow at rest up to the deck the arm becomes
@export var lifts := 192.0
## from the elbow at rest down to the water
@export var stands := 56.0
## where it sleeps, 1 to the right. It wakes to where the ring came from
@export_enum("Left:-1", "Right:1") var rests_to := 1
## only a bell of this emblem calls it, any when empty
@export var answers: Emblem
@export_group("Seconds")
@export var rises := 0.45
## open over him before it falls, his time to get away
@export var looms := 0.25
@export var falls := 0.15
@export var lies := 2.4
## its edge flickers at the end of that
@export var warns := 0.5
@export var sinks := 0.5

# share of the way up, of its length seen, angle from upright to the side it falls to
var lift := 0.0
var reach := 1.0
var turn := PI
var open := 0.0
var side := 1.0

@onready var _machine: FSM = $FSM
@onready var _figure: HandFigure = $Figure
@onready var _deck: HandDeck = $Deck
@onready var _sound: SoundCue = $Sound


func _ready() -> void:
	add_to_group(BellWave.HEARERS)
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	side = rests_to
	_figure.fit(length, stands)
	_deck.fit(length)
	_machine.host = self


func reset() -> void:
	_deck.carry(false)
	_machine.change_state_to_default()
	# its last picture stays until he is back
	set_physics_process(true)


func ring_passes(from: Vector2, was: float, now: float, what: BellWave.Call) -> bool:
	if not BellWave.passes(from, was, now, Vector2(global_position.x, 0.0)):
		return false
	var off := from.x - global_position.x
	var calls := answers == null or what.emblem == answers
	if calls and not is_physics_processing() and absf(off) < what.reach and off > hears.x and off < hears.y:
		side = signf(off) if off != 0.0 else 1.0
		_machine.change_state_to(_machine.states.RISES)
		_figure.wake(side)
		set_physics_process(true)
	else:
		_figure.stir()
	return true


## a bell that was not heard, only the crow has something to say
func shrug() -> void:
	_figure.call_out()
	_sound.say(&"crow")


func rest() -> void:
	lift = 0.0
	reach = 1.0
	turn = PI
	open = 0.0
	side = rests_to
	_show()
	_figure.sleep()
	set_physics_process(false)


# he is hit by all it swept since that turn
func sweep(was: float) -> void:
	var player := GameManager.get_player()
	if player == null or player.is_dead:
		return
	var body := player.body_rect()
	var corners := PackedVector2Array([body.position, Vector2(body.end.x, body.position.y), body.end, Vector2(body.position.x, body.end.y)])
	var swept := PackedVector2Array([to_global(_elbow()), to_global(_tip(was)), to_global(_tip(turn))])
	if not Geometry2D.intersect_polygons(swept, corners).is_empty():
		turn = FLAT
		reach = 1.0
		_show()
		_figure.splash()
		player.die()


func land() -> void:
	_deck.lie(Vector2(side * length * 0.5, -lifts))
	_figure.splash()
	var under := Rect2(global_position + Vector2(minf(side, 0.0) * length, -lifts), Vector2(length, THICK * 2.0))
	for boards: ThickBoards in get_tree().get_nodes_in_group(ThickBoards.GROUP):
		if boards.box().intersects(under):
			boards.smash()
	for house: WalkingHouse in get_tree().get_nodes_in_group(WalkingHouse.GROUP):
		if absf(house.at.y) < WalkingHouse.HERE and absf(house.at.x - under.get_center().x) < house.build.half() + length * 0.5:
			house.go_under()
	var player := GameManager.get_player()
	if player != null and absf(player.global_position.x - under.get_center().x) < NEAR:
		player.camera.shake(BLOW.x, BLOW.y)
	fell.emit()


func shine(share: float) -> void:
	_deck.shine(share)


func let_go() -> void:
	_deck.carry(false)


func _physics_process(delta: float) -> void:
	_machine.step(delta)
	_show()


func _show() -> void:
	_figure.pose(_elbow(), reach, side * turn, side, open)


func _elbow() -> Vector2:
	return Vector2(0.0, (THICK - lifts) * lift)


func _tip(at: float) -> Vector2:
	return _elbow() + Vector2.UP.rotated(side * at) * length * reach
