class_name RecordedSwing
extends RopeSwing
## moves a rope by where the hands were in a recording, which knows where they go next

const LOOK_AHEAD := 24
## so many ticks in a row tell a tight rope from the top of a fall
const TIGHT_FOR := 4
## what the recording rounds off (px)
const ROUNDED := 0.2
## how far off his place between two samples can be (px)
const GUESSED := 2.0

var _grip: RecordedGrip
var _hands := Vector2.ZERO
var _on := false


func _init(rope: Rope, grip: RecordedGrip) -> void:
	super(rope)
	_grip = grip


func is_held() -> bool:
	return _on


func hands_at() -> Vector2:
	return _hands


func take(length: float) -> void:
	_on = true
	_hands = _grip.hands_in(0)
	_last_hands = _hands
	bends.clear()
	# a part of a recording can begin while he hangs there
	held_length = _reach(_hands) if _grip.is_held_in(-1) else length
	var moves_inward := (_hands - _grip.hands_in(-1)).dot(_hands - _pivot()) < 0.0
	taut = _reach(_hands) >= held_length - TAUT_TOLERANCE and not moves_inward


func follow(delta: float) -> void:
	_hands = _hands_in(0, delta)
	if _rope.is_long():
		bends.update(_rope.get_world_2d().direct_space_state, _rope.global_position, _last_hands, _hands, held_length)
	_last_hands = _hands
	held_length = clampf(_coming_length(delta), _shortest_grip(), _rope.max_held_length())
	if _grip.is_held_in(1):
		var pulled_to := maxf(held_length, _reach(_hands) - _rope.settings.grab_pull_speed * delta)
		taut = absf(_reach(_hands_in(1, delta)) - pulled_to) < (TAUT_TOLERANCE if _grip.is_on_row(1) else GUESSED)


func let_go() -> void:
	super()
	_on = false


# on a tight rope the hands get no nearer to its top than by climbing
func _coming_length(delta: float) -> float:
	var climb := _rope.settings.climb_speed * delta
	var reach := _reach(_hands)
	var climbed := 0.0
	var length := held_length
	var tight := 0
	for tick in range(1, LOOK_AHEAD):
		if not _grip.is_held_in(tick):
			break
		var next := _reach(_hands_in(tick, delta))
		var moved := absf(next - reach)
		reach = next
		if moved < ROUNDED or absf(moved - climb) < ROUNDED:
			if tight == 0:
				length = clampf(held_length, reach - climbed, reach + climbed)
			tight += 1
			if tight == TIGHT_FOR or (taut and tick == 1):
				return length
		else:
			tight = 0
			length = held_length
		climbed += climb if _grip.climbs_in(tick) else 0.0
	return length


func _hands_in(ticks: int, delta: float) -> Vector2:
	var pulled := _rope.settings.grab_pull_speed * delta if taut else 0.0
	return _grip.hands_round(_pivot(), ticks, pulled, _rope.settings.climb_speed * delta)


func _reach(at: Vector2) -> float:
	return bends.wrapped_length() + at.distance_to(_pivot())
