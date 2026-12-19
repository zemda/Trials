class_name AimLockReticle
extends Node2D

const LOCKED_COLOR := Color(0.75, 0.88, 1.0)
const UNREACHABLE_COLOR := Color(0.6, 0.6, 0.68, 0.55)
const SETTLE_TIME := 0.14
const REST_GAP := 1.0
const SWING := 3.0
const SIZE := 4.0

# called with gap in px to place the four corners
var layout: Callable

var _aim := HookPoint.Aim.NONE
var _time := 0.0


func set_aim(state: HookPoint.Aim) -> void:
	if state == _aim:
		return
	_aim = state
	_time = 0.0


func progress() -> float:
	return clampf(_time / SETTLE_TIME, 0.0, 1.0)


func is_settled() -> bool:
	return _aim == HookPoint.Aim.NONE or _time >= SETTLE_TIME


func advance(delta: float, covered: bool) -> void:
	_time += delta
	visible = _aim != HookPoint.Aim.NONE and not covered
	if not visible:
		return
	var locked := _aim == HookPoint.Aim.LOCKED
	var swing := SWING * (1.0 - progress()) * (1.0 - progress()) if locked else 1.0
	layout.call(roundf(REST_GAP + swing))
	modulate = LOCKED_COLOR if locked else UNREACHABLE_COLOR
