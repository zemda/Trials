class_name HookLinePath

const SEGMENT := 6.0
const WAVE_LENGTH := 34.0
const WAVE_SPEED := 28.0


static func wavy(from: Vector2, to: Vector2, amplitude: float, time: float, travelling: bool) -> PackedVector2Array:
	var length := from.distance_to(to)
	var points := PackedVector2Array([from])
	if absf(amplitude) >= 0.05 and length > SEGMENT:
		var across := (to - from).orthogonal() / length
		var steps := ceili(length / SEGMENT)
		for i in range(1, steps):
			var u := float(i) / steps
			var wave := sin(TAU * (1.0 - u) * length / WAVE_LENGTH - time * WAVE_SPEED) if travelling else 1.0
			points.append(from.lerp(to, u) + across * amplitude * sin(PI * u) * wave)
	points.append(to)
	return points


static func length_of(path: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i - 1].distance_to(path[i])
	return total


static func cut(path: PackedVector2Array, keep: float) -> PackedVector2Array:
	var points := PackedVector2Array([path[0]])
	for i in range(1, path.size()):
		var piece := path[i - 1].distance_to(path[i])
		if piece >= keep:
			if keep > 0.0:
				points.append(path[i - 1].move_toward(path[i], keep))
			return points
		keep -= piece
		points.append(path[i])
	return points
