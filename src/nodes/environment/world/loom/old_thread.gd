class_name OldThread
extends Node2D
## Somebody's thread, tied before he came. A slam on its frayed spot tears it, or it tears behind him. A switch, on once it is torn.

const HAIRS := 3
const BALE := Vector2(22.0, 20.0)
const CORD := 14.0

## the right end, from here which is the left one
@export var to := Vector2(160.0, 0.0)
@export var channel := ""
## Colour and glyph index, -1 derives them from the channel
@export var symbol := -1
@export var cable := true
## where it is worn, from 0 at the left end to 1
@export_range(0.0, 1.0) var frayed := 0.5
## px to both sides of that a slam tears it, 0 and no slam does
@export var reach := 24.0
## px/s it tears behind him from the end he came on, 0 and it does not
@export var tear_speed := 0.0
## seconds from his first step on it
@export var tear_delay := 0.35
## px the bale on the frayed spot falls when it tears, 0 and nothing hangs there
@export var drop := 0.0
@export var fall := 620.0
@export var worn := Color(0.62, 0.56, 0.5)
@export var frays := Color(0.92, 0.86, 0.74)

@export_storage var _kept := false

var _torn := false
var _from_right := false
var _since := -1.0
var _front := 0.0
var _fallen := 0.0
var _speed := 0.0
var _trigger: SwitchTrigger

@onready var _line: ThreadLine = $Line


func _init() -> void:
	process_physics_priority = 5
	add_to_group("switch_triggers")
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	add_to_group(LevelManager.KEEPS)


func _enter_tree() -> void:
	SwitchLink.bump()


func _exit_tree() -> void:
	SwitchLink.bump()


func _ready() -> void:
	var glyph := Sprite2D.new()
	glyph.centered = false
	glyph.position = Vector2(-3.0, 6.0)
	add_child(glyph)
	_trigger = SwitchTrigger.new(self, queue_redraw, func(_on: bool) -> void: queue_redraw())
	_trigger.bind(glyph)
	glyph.visible = not channel.is_empty()
	_line.severed.connect(func(_of: ThreadLine) -> void: _tear())
	_hang()


func _physics_process(delta: float) -> void:
	_trigger.refresh_look()
	_trigger.refresh_cables(cable and not channel.is_empty())
	if _torn:
		if _fallen < drop:
			_speed += fall * delta
			_fallen = minf(_fallen + _speed * delta, drop)
			queue_redraw()
	elif tear_speed > 0.0:
		_tear_behind(delta)


func _draw() -> void:
	var length := to.length()
	var along := to / length
	var spot := to * frayed
	if not _torn:
		# hairs where it is worn, all along when it will not hold
		var from := 0.0 if tear_speed > 0.0 else frayed * length - reach
		var until := length if tear_speed > 0.0 else frayed * length + reach
		var x := maxf(from, _front if not _from_right else 0.0)
		while x < minf(until, length - (_front if _from_right else 0.0)):
			for i in HAIRS:
				var root := along * (x + i * 2.0)
				draw_line(root, root + Vector2(i * 5.0 - 5.0, 9.0 - i * 8.0), frays, 1.0)
			x += 9.0 if tear_speed == 0.0 else 22.0
	else:
		for end: Vector2 in [Vector2.ZERO, to]:
			draw_line(end, end + Vector2((8.0 if end == Vector2.ZERO else -8.0), 22.0), worn, 2.0)
	if drop > 0.0:
		var top := spot + Vector2(0.0, CORD + _fallen)
		if not _torn:
			draw_line(spot, top, worn, 2.0)
		draw_rect(Rect2(top - Vector2(BALE.x * 0.5, 0.0), BALE), worn.darkened(0.2))
		draw_rect(Rect2(top - Vector2(BALE.x * 0.5, 0.0), BALE), frays, false, 2.0)


func is_on() -> bool:
	return _torn


func snapshot_on() -> bool:
	return _kept


func keep() -> void:
	_kept = _torn


func reset() -> void:
	_hang()


func cable_start() -> Vector2:
	return to_global(to * frayed + Vector2(0.0, CORD))


func _hang() -> void:
	_torn = _kept
	_since = -1.0
	_front = 0.0
	_speed = 0.0
	_fallen = drop if _torn else 0.0
	_line.drop()
	if not _torn:
		_line.tie(global_position, global_position + to, false)
		var share := reach / to.length()
		_line.frayed = Vector2(frayed - share, frayed + share) if reach > 0.0 else Vector2(2.0, 2.0)
		_line.modulate = worn
	_trigger.set_on(_torn)
	queue_redraw()


func _tear_behind(delta: float) -> void:
	if _since < 0.0:
		var player := GameManager.get_player()
		if not _line.carries(player):
			return
		_since = 0.0
		_from_right = _line.share_at(player.global_position.x) > 0.5
		_line.hum(60.0)
		return
	_since += delta
	if _since <= tear_delay:
		return
	_front += tear_speed * delta
	if _front >= _line.length():
		_tear()
		return
	_line.trim(0.0 if _from_right else _front, _front if _from_right else 0.0)
	queue_redraw()


func _tear() -> void:
	if _torn:
		return
	_torn = true
	_line.sever()
	if tear_speed > 0.0 and _front >= _line.length():
		_line.drop()
	_trigger.set_on(true)
	queue_redraw()
