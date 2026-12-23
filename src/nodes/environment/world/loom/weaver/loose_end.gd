class_name LooseEnd
extends Area2D
## An old yarn that hangs into the shaft. He takes its end along, it goes tight and is woven into the cloth under him.

signal taken(end: LooseEnd)

const GROUP := &"loose_ends"

## it sways that far, in radians, and that often in a second
@export var sways := 0.07
@export var swings := 0.35
## its peg comes out of the right wall
@export var from_right := false
## pitch of its note
@export var note := 1.0

var _time := 0.0

@onready var _peg: Sprite2D = $Peg
@onready var _yarn: Sprite2D = $Yarn
@onready var _tight: Line2D = $Tight
@onready var _cue: SoundCue = $Cue
@onready var _seen: VisibleOnScreenNotifier2D = $Seen


func _init() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	_cue.note = note
	if from_right:
		_peg.flip_h = true
		_peg.position.x *= -1.0
	_seen.screen_entered.connect(set_process.bind(true))
	_seen.screen_exited.connect(set_process.bind(false))
	body_entered.connect(func(_body: Node2D) -> void: taken.emit(self))
	set_process(false)
	reset()


func reset() -> void:
	set_deferred(&"monitoring", true)
	_yarn.visible = true
	_tight.visible = false


## where it goes into the cloth
func tie(to: Vector2) -> void:
	set_deferred(&"monitoring", false)
	_yarn.visible = false
	_tight.visible = true
	_tight.set_point_position(1, to_local(to))
	_cue.say(&"hum")


## comes out of the cloth it hung from
func slip() -> void:
	set_deferred(&"monitoring", false)
	_yarn.visible = false


func sound(pitch: float) -> void:
	_cue.note = pitch
	_cue.say(&"hum")


func _process(delta: float) -> void:
	_time += delta
	_yarn.rotation = sin(_time * TAU * swings + position.y) * sways
