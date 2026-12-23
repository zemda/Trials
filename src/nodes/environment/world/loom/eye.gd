class_name Eye
extends Node2D
## An iron ring with a lamp. A switch, on while a tied thread runs through it.

signal changed(on: bool)

@export var channel := ""
## Colour and glyph index, -1 derives them from the channel
@export var symbol := -1
@export var cable := true
@export var radius := 12.0
## degrees a thread may be off the sleeve, which lies along the rotation. 90 is a plain ring, any way
@export_range(1.0, 90.0) var slack := 90.0
## seconds its lamp takes to go out, so long it still counts
@export var fade := 0.0

var _seen := -1
var _trigger: SwitchTrigger
var _threaded := false
var _glow := 0.0

@onready var _lamp: Sprite2D = $Lamp
@onready var _light: Sprite2D = $Light


func _init() -> void:
	add_to_group(SwitchTarget.TRIGGERS)
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _enter_tree() -> void:
	SwitchLink.bump()


func _exit_tree() -> void:
	SwitchLink.bump()


func _ready() -> void:
	var glyph := Sprite2D.new()
	glyph.centered = false
	glyph.position = Vector2(-3.0, radius + 3.0)
	add_child(glyph)
	($Sleeve as Sprite2D).visible = slack < 90.0
	_trigger = SwitchTrigger.new(self, _paint, _open)
	_trigger.bind(glyph)
	_trigger.paint_glyph()


func _physics_process(delta: float) -> void:
	_trigger.refresh_look()
	_trigger.refresh_cables(cable)
	if _seen != ThreadLine.changes:
		_seen = ThreadLine.changes
		_threaded = _is_threaded()
		if _threaded:
			_glow = 1.0
			_paint()
	if not _threaded and _glow > 0.0:
		_glow = maxf(_glow - delta / fade, 0.0) if fade > 0.0 else 0.0
		_paint()
	var lit := _glow > 0.0
	if lit != _trigger.on:
		_trigger.set_on(lit)
		($Cue as SoundCue).say_either(lit, &"eye_on", &"eye_off")
		_trigger.paint_glyph()


func _paint() -> void:
	_light.modulate = Color(SwitchLink.accent(self, symbol, channel), _glow)


func _open(on: bool) -> void:
	_lamp.frame = int(on)
	_light.visible = on
	changed.emit(on)


func is_on() -> bool:
	return _trigger.on if _trigger != null else false


## death rolls all threads up, so no flag keeps it lit
func snapshot_on() -> bool:
	return false


func reset() -> void:
	_seen = -1
	_threaded = false
	_glow = 0.0
	if _trigger.on:
		_trigger.set_on(false)
		_trigger.paint_glyph()


func cable_start() -> Vector2:
	return global_position + Vector2(0.0, -radius - 8.0)


func _is_threaded() -> bool:
	for line: ThreadLine in get_tree().get_nodes_in_group(ThreadLine.GROUP):
		if line.way != ThreadLine.Way.TIED:
			continue
		var off := wrapf(rad_to_deg(line.slope() - global_rotation), -90.0, 90.0)
		if absf(off) <= slack and Geometry2D.segment_intersects_circle(line.left, line.right, global_position, radius) >= 0.0:
			return true
	return false
