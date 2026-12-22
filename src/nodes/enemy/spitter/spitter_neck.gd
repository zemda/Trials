class_name SpitterNeck
extends RefCounted
## a bare neck between chest and skull. its joints swing on their weights, its length stays

const Weight := SpitterBody.Weight
const LINKS := 4
const LINK := 5.0
const LONG := LINKS * LINK
const PASSES := 3
## which way its three joints leave the straight line when it folds, above zero is up and back
const BOWED := Vector3(0.75, 1.0, 0.75)
const BUCKLED := Vector3(-0.7, 0.0, 0.7)

## in the world, the first is in its chest and the last in the skull
var joints := PackedVector2Array()


func _init() -> void:
	joints.resize(LINKS + 1)


## the skull goes where its neck lets it
func swing(chest: Vector2, seat: Vector2, weights: Weights) -> void:
	joints[0] = chest
	for i in LINKS:
		joints[i + 1] = _link(joints[i], seat + weights.at[Weight.LOW + i])
		weights.at[Weight.LOW + i] = joints[i + 1] - seat


## the skull is led and the neck goes after it, by its weights or by a share of how it would fold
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


## 0 is in the belly, 1 under the jaw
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
