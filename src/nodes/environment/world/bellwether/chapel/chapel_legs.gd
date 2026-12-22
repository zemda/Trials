class_name ChapelLegs
extends ChapelBrush

const CAP := preload(ART + "kneecap.svg")
const HIPS := Vector2(96.0, 480.0)
const HIP := -144.0
const ANKLE := Vector2(68.0, 14.0)
const FOOT_SUNK := 16.0
const CAP_TOP := Vector2(48.0, 6.0)
# the joint lies under the top of the cap
const JOINT_LOW := 17.0
const SHIN_FALLS := 1.7
const KNEES: Array[Vector2] = [Vector2(-19.0, 38.0), Vector2(595.0, 38.0)]
# of the thigh when she stands square
const BRACED: Array[float] = [2.0945, 1.0471]


func legs(first: int) -> void:
	for up in TURNS:
		_up = up
		if up > 0.0:
			for i in 2:
				_splash(first + i)
		for i in 2:
			_leg(first + i)
	_up = 1.0


func _side(i: int) -> float:
	return 1.0 if i % 2 == 1 else -1.0


func _knee_of(i: int, hip: Vector3) -> Vector3:
	var z := hip.z
	if pose.lame & (1 << i) != 0:
		return Vector3(pose.at.x + KNEES[i % 2].x, BED_Y - KNEES[i % 2].y - pose.drop, z)
	var knee := TwoBone.joint(Vector2(hip.x, -hip.y), Vector2(pose.feet[i].x, -pose.feet[i].y - FOOT_SUNK), build.upper, build.lower, Vector2(_side(i), 0.0))
	return Vector3(knee.x, -knee.y, z)


func _leg(i: int) -> void:
	var z := DEEP if i > 1 else 0.0
	var hip := _over(Vector2(HIPS[i % 2], HIP), z)
	var knee := _knee_of(i, hip)
	var low := knee - Vector3(0.0, JOINT_LOW, 0.0)
	var foot := Vector3(pose.feet[i].x, pose.feet[i].y + FOOT_SUNK, z)
	if pose.lame & (1 << i) == 0:
		_foot(foot, foot.y)
		_bone(build.shin, low, foot)
	elif pose.fell[i] < SHIN_FALLS:
		_falling_shin(i, low, foot)
	_bone(build.thigh, hip, low)
	var turn := (Vector2(low.x - hip.x, hip.y - low.y).angle() - BRACED[i % 2]) * 0.6 if pose.lame & (1 << i) == 0 else 0.0
	_canvas.draw_set_transform_matrix(Transform2D(turn, Vector2(1.0, _up) * size_at(z), 0.0, _seen(knee)))
	if pose.lame & (1 << i) != 0:
		_canvas.draw_texture(STUMP, Vector2(-32.0, 22.0), _tone(BODY))
	_canvas.draw_texture(CAP, -CAP_TOP, _tone(BODY))


# over its foot it goes, outwards, and under
func _falling_shin(i: int, low: Vector3, foot: Vector3) -> void:
	var falls := pose.fell[i] * pose.fell[i]
	var way := Vector2(low.x - foot.x, low.y - foot.y).rotated(-_side(i) * falls * 1.1)
	foot.y -= 70.0 * falls
	_bone(build.shin, foot + Vector3(way.x, way.y, 0.0), foot)


func _foot(ankle: Vector3, lifted: float) -> void:
	var tall := build.foot.get_height()
	var shown := minf(ankle.y + ANKLE.y, tall)
	if shown <= 0.0:
		return
	var closed := smoothstep(FOOT_SUNK + 4.0, FOOT_SUNK + 40.0, lifted)
	_canvas.draw_set_transform_matrix(Transform2D(Vector2(lerpf(1.0, 0.56, closed), 0.0) * size_at(ankle.z), Vector2(0.0, _up * lerpf(1.0, 1.2, closed)) * size_at(ankle.z), _seen(ankle)))
	_canvas.draw_texture_rect_region(build.foot, Rect2(-ANKLE, Vector2(build.foot.get_width(), shown)), Rect2(0.0, 0.0, build.foot.get_width(), shown), _tone(BODY))


func _splash(i: int) -> void:
	if pose.lame & (1 << i) == 0:
		_waves(Vector2(pose.feet[i].x, pose.feet[i].z), pose.rests[i], SPLASH)
