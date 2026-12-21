class_name RouteMargin
extends RefCounted
## How far one move of a leg may slip: the leg is replayed from its checkpoint once per value and the
## run of passing values around the baseline is the band.

var _route: LevelRoute


func _init(route: LevelRoute) -> void:
	_route = route


static func around(baseline: float, count: int, step := 0.25) -> Array:
	var values := []
	for i in range(-count, count + 1):
		values.append(baseline + i * step)
	return values


static func band_of(results: Array[bool], index: int) -> int:
	if index < 0 or not results[index]:
		return 0
	var low := index
	while low > 0 and results[low - 1]:
		low -= 1
	var high := index
	while high < results.size() - 1 and results[high + 1]:
		high += 1
	return high - low + 1


func sweep(play: Callable, values: Array, leg_index: int) -> Array[bool]:
	var results: Array[bool] = []
	for value in values:
		await _route.begin()
		await _route.respawn_at(leg_index)
		var ok: bool = await play.call(value)
		results.append(ok and _route.deaths == 0)
		await _route.release_inputs()
	return results


func band(play: Callable, values: Array, leg_index: int, baseline: Variant, metric_name: String) -> int:
	var results := await sweep(play, values, leg_index)
	var found := band_of(results, values.find(baseline))
	_route.metric(metric_name, found)
	_route.metric(metric_name + "_ok", "".join(results.map(func(ok: bool) -> String: return "1" if ok else "0")))
	return found
