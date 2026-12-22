class_name LurkerChain
extends VerletBody
## its body hangs from its hands like a chain, only the arms pull

enum { GROWN, FREE, CHEST, HIPS, KNEE_FORE, KNEE_HIND, FOOT_FORE, FOOT_HIND }

const GRAVITY := Vector2(0.0, 900.0)
## from the chest, for hanging limp
const REST: PackedVector2Array = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2(-0.4, 9.6), Vector2(1.6, 15.3), Vector2(-1.8, 15.4), Vector2(1.0, 21.3),
		Vector2(-3.0, 21.3)]
const STILL := 0.6
## he reaches this far around his middle (px)
const HIS_HALF := 17.0
const SHOVED := 0.5


func _init() -> void:
	for at in REST:
		add_point(at)
	pinned[GROWN] = 1
	tie(GROWN, CHEST, 1.0)
	tie(FREE, CHEST, 1.0)
	link(CHEST, HIPS)
	link(HIPS, KNEE_FORE)
	link(HIPS, KNEE_HIND)
	link(KNEE_FORE, FOOT_FORE)
	link(KNEE_HIND, FOOT_HIND)
	keep = 0.985
	iterations = 3


## at once, as if it had hung there for long. arms has a length for each hand
func hang(hands: Array[Grip], arms: Vector2) -> void:
	var half := (hands[FREE].position - hands[GROWN].position) * 0.5
	var chest := hands[GROWN].position + half + Vector2(0.0, sqrt(maxf(minf(arms.x, arms.y) ** 2 - half.x * half.x, 0.0)))
	for i in points.size():
		points[i] = hands[i].position if i <= FREE else chest + REST[i]
	previous = points.duplicate()


## braced arms hold it up as well. how hard they catch it in this tick (px/s)
func swing(hands: Array[Grip], arms: Vector2, braced: bool, legs: Vector2, delta: float) -> float:
	for i in 2:
		pinned[i] = 1 if hands[i].holds or hands[i].found > 0.0 else 0
		if pinned[i] == 1:
			previous[i] = points[i]
			points[i] = hands[i].position
		stretch(i, arms[i], braced and hands[i].holds)
	push(KNEE_FORE, legs * GRAVITY.y * delta, delta)
	push(KNEE_HIND, legs * GRAVITY.y * 0.7 * delta, delta)
	var before := points[CHEST]
	var falls := before.y - previous[CHEST].y
	step(GRAVITY, delta)
	return (falls - (points[CHEST].y - before.y)) / delta


func hush() -> void:
	for i in range(CHEST, points.size()):
		previous[i] = points[i].lerp(previous[i], STILL)


func shove(him: Vector2) -> void:
	push_out(him, HIS_HALF, SHOVED)


func speed_of(i: int, delta: float) -> Vector2:
	return (points[i] - previous[i]) / delta
