extends RefCounted
## Builds movement takes. Positions are world px, the stage floor is at y 320, inputs are physics ticks.

const START := Vector2(200, 311)
const GAZE := Vector2(60, -12)
const WIDE := Vector2i(160, 96)
const TALL := Vector2i(96, 128)
const TALL_CENTRE := Vector2(200, 264)


static func make(ticks: int, inputs: Array, extra := {}) -> Dictionary:
	var events: Array = []
	for part: Array in inputs:
		for event: Array in part:
			events.append([event[0], events.size(), event.slice(1)])
	events.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var ordered := events.map(func(e: Array) -> Array: return [e[0]] + e[2])
	return {"start": START, "ticks": ticks, "events": ordered, "stage": {}, "gaze": GAZE}.merged(extra, true)


static func hold(action: StringName, from: int, to: int) -> Array:
	return [[from, "press", action], [to, "release", action]]


static func tap(action: StringName, at: int) -> Array:
	return hold(action, at, at + 2)


static func gaze(at: int, offset: Vector2) -> Array:
	return [[at, "gaze", offset]]


static func shoot(at: int, target: Vector2, release_at: int) -> Array:
	return [[at, "shoot", target], [release_at, "release", &"grapple"]]
