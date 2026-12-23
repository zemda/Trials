class_name WeaverLamps
extends Node2D
## One lantern on every ledge. The one burns that his next flight has to end at to tie her, or the ledge it can begin at.

const TILE := 16.0
## tiles he may stand from the lamp of his ledge
const NEAR := Vector2(10.0, 1.5)

@export var fight: WeaverFight

var _lamps: Array[WeaverLamp] = []
## the one of the ledge he stood on last
var _his: WeaverLamp
var _stage: WeaverStage
var _flew := false


func _ready() -> void:
	_lamps.assign(get_children())
	add_to_group(LevelManager.STANDS_STILL)
	fight.stage_began.connect(_on_stage_began)
	fight.spool.laid.connect(_on_laid)


func put_out() -> void:
	_stage = null
	for lamp in _lamps:
		lamp.put_out()


func _physics_process(_delta: float) -> void:
	var goal: WeaverLamp = null
	if _shows():
		_his = _under_him()
		if _his != null:
			goal = _next_from(_his)
	for lamp in _lamps:
		lamp.light(lamp == goal)


func _shows() -> bool:
	if _stage == null or not fight.beat.runs or fight.weaver.bar_from < 0:
		return false
	return _stage.lamps == WeaverStage.Lamps.ALWAYS or _stage.lamps == WeaverStage.Lamps.FIRST_FLIGHT and not _flew


func _under_him() -> WeaverLamp:
	var player := GameManager.get_player()
	if not player.is_on_floor():
		return _his
	var body := player.body_rect()
	var feet := to_local(Vector2(body.get_center().x, body.end.y))
	for lamp in _lamps:
		var off := (lamp.position - feet).abs() / TILE
		if off.x < NEAR.x and off.y < NEAR.y:
			return lamp
	return _his


func _next_from(his: WeaverLamp) -> WeaverLamp:
	var goal := _across(his)
	if goal != null:
		return goal
	for lamp in _lamps:
		if _is_beside(lamp, his) and _across(lamp) != null and (goal == null or _off(lamp, his) < _off(goal, his)):
			goal = lamp
	return goal


## the highest one on the other side that a flight from there ties her at
func _across(from: WeaverLamp) -> WeaverLamp:
	var goal: WeaverLamp = null
	for lamp in _lamps:
		if _is_beside(lamp, from) or lamp.position.y < from.position.y - 1.0:
			continue
		if fight.would_tie(from.global_position, lamp.global_position) and (goal == null or lamp.position.y < goal.position.y):
			goal = lamp
	return goal


func _is_beside(one: WeaverLamp, other: WeaverLamp) -> bool:
	return signf(one.position.x) == signf(other.position.x)


func _off(one: WeaverLamp, other: WeaverLamp) -> float:
	return absf(one.position.y - other.position.y)


func _on_stage_began(stage: WeaverStage) -> void:
	_stage = stage
	_flew = false


func _on_laid(line: ThreadLine) -> void:
	_flew = _flew or line.left.x < global_position.x and line.right.x > global_position.x
