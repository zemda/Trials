class_name WhenSwitched
extends Node
## Its parent goes along with a plate or an eye: a beam sinks, a chain runs, a wheel turns. It swings into its place.

@export var channel := ""
## which of several plates or eyes on this channel, counted from the left, -1 goes with any of them
@export var which := -1
## px to its other place
@export var travel := Vector2.ZERO
## radians to its other place
@export var turns := 0.0
@export var hz := 1.6
@export_range(0.0, 1.0) var damping := 0.35
## key of the map's sound kit, heard each time it goes
@export var says := &""
@export_range(0.0, 1.0) var force := 0.5
## share of its way it dips when he is too light for the plate
@export_range(0.0, 1.0) var dips := 0.0
## heard as it dips
@export var knocks := &""

var _goal := 0.0
var _cue: SoundCue
var _swing: RigSpring

@onready var _part: Node2D = get_parent()
@onready var _home := _part.position
@onready var _angle := _part.rotation


func _ready() -> void:
	set_process(false)
	_swing = RigSpring.new(hz, damping)
	if says != &"" or knocks != &"":
		_cue = SoundCue.new()
		add_child(_cue)
	var sources := SwitchLink.find_sources(_part, channel)
	sources.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.x < b.global_position.x)
	for i in sources.size():
		if which < 0 or which == i:
			sources[i].changed.connect(_on_changed)
			if dips > 0.0 and sources[i].has_signal(&"strained"):
				sources[i].strained.connect(_on_strained)


func _process(delta: float) -> void:
	var along := _swing.step(_goal, delta)
	_part.position = _home + travel * along
	_part.rotation = _angle + turns * along
	set_process(_swing.velocity != 0.0)


func _on_changed(on: bool) -> void:
	_goal = 1.0 if on else 0.0
	set_process(true)
	_say(says)


func _on_strained() -> void:
	# a push that carries it about as far as dips
	_swing.velocity += dips * TAU * hz * 1.6
	set_process(true)
	_say(knocks)


func _say(what: StringName) -> void:
	if what != &"":
		_cue.say_at(_part.global_position, what, force)
