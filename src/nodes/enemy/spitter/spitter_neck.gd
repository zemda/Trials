class_name SpitterNeck
extends RefCounted

const Weight := SpitterBody.Weight
const LINKS := 4
const LINK := 5.0
const LONG := LINKS * LINK
const PASSES := 3
const BOWED := Vector3(0.75, 1.0, 0.75)
const BUCKLED := Vector3(-0.7, 0.0, 0.7)

var joints := PackedVector2Array()


func _init() -> void:
	joints.resize(LINKS + 1)


func swing(chest: Vector2, seat: Vector2, weights: Weights) -> void:
	joints[0] = chest
	for i in LINKS:
		joints[i + 1] = _link(joints[i], seat + weights.at[Weight.LOW + i])
		weights.at[Weight.LOW + i] = joints[i + 1] - seat


func follow(chest: Vector2, seat: Vector2, weights: Weights, skull: Vector2, folds := 0.0, bends := BOWED, side := 1.0) -> void:
	for i in LINKS:
		joints[i + 1] = seat + weights.at[Weight.LOW + i]
	if folds > 0.0:
		_fold(chest, skull, folds, bends * side)
	for again in PASSES:
		joints[LINKS] = skull
		for i in range(LINKS - 1, 0, -1):
			joints[i] = _link(joints[i + 1], joints[i])
		joints[0] = chest
		for i in LINKS:
			joints[i + 1] = _link(joints[i], joints[i + 1])
	for i in LINKS:
		weights.at[Weight.LOW + i] = joints[i + 1] - seat


func throat(share: float, belly: Vector2) -> Vector2:
	var along := clampf(share, 0.0, 1.0) * (LINKS + 1)
	var i := mini(int(along), LINKS)
	return (belly if i == 0 else joints[i - 1]).lerp(joints[i], along - i)


func _fold(chest: Vector2, skull: Vector2, share: float, bends: Vector3) -> void:
	var line := skull - chest
	var far := maxf(line.length(), 0.01)
	var deep := line.orthogonal() * (sqrt(maxf(0.375 * far * (LONG - far), 0.0)) / far)
	for i in LINKS - 1:
		joints[i + 1] = joints[i + 1].lerp(chest + line * ((i + 1.0) / LINKS) + deep * bends[i], share)


func _link(from: Vector2, toward: Vector2) -> Vector2:
	var way := toward - from
	return from + way * (LINK / maxf(way.length(), 0.01))
