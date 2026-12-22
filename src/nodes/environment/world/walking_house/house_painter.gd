class_name HousePainter
extends RefCounted

# the shaders have the same
const EYE := 600.0
const BED := 14.0
# from the end of a bone picture to the joint
const JOINT := 8.0
# up and down from the ankle
const FOOT := Vector2(6.0, 18.0)
const CLOSED := Vector2(0.5, 1.25)
# front to back, ridge to floor
const GABLE: PackedVector2Array = [Vector2(0.0, 1.0), Vector2(0.0, 0.5), Vector2(0.5, 0.0), Vector2(1.0, 0.5), Vector2(1.0, 1.0)]
const GABLE_FAN: PackedInt32Array = [0, 1, 2, 0, 2, 3, 0, 3, 4]
# read by house.gdshader
const BODY := Color(0.0, 0.0, 0.0)
const LIGHTS := Color(1.0, 0.0, 0.0)
const MIRRORED := Color(0.0, 1.0, 0.0)
const PLAIN := Color(0.0, 0.0, 1.0)
const RING_LIFE := 1.7
const RING_REACH := Vector2(9.0, 62.0)
const RING_SHINE := 0.5
const RING_LATE: Array[float] = [0.0, 0.22]
# x under the foot, share of the step at which it lets go
const DROPS: Array[Vector2] = [Vector2(-13.0, 0.12), Vector2(5.0, 0.2), Vector2(14.0, 0.3), Vector2(-4.0, 0.42), Vector2(9.0, 0.55)]
const DROP_FALL := 150.0
const DROP_SHINE := 0.55
# the mirrored one first
const TURNS: Array[float] = [-1.0, 1.0]

var build: HouseBuild
var water := 0.0
var emblem: Texture2D
var walks := true

var _canvas: CanvasItem
var _center := Vector2.ZERO
# the plane the canvas lies on is smaller already
var _base := 1.0
var _up := 1.0
var _shift := 0.0
var _corners := PackedVector2Array(GABLE)
var _corners_uv := PackedVector2Array(GABLE)


static func size_at(z: float) -> float:
	return EYE / (EYE + z - HouseRows.eye())


func paint(canvas: CanvasItem, pose: HousePose, center: Vector2, base := 1.0, shift := 0.0) -> void:
	_canvas = canvas
	_shift = shift
	_center = center
	_base = base
	for up in TURNS:
		_up = up
		if up > 0.0:
			_rings(pose)
		if walks:
			_legs(pose, 2)
			if build.legs_behind:
				_legs(pose, 0)
		_flank(pose)
		_body(pose)
		if walks and not build.legs_behind:
			_legs(pose, 0)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


# x along the row, y over the water, z behind the play plane
func _seen(place: Vector3) -> Vector2:
	return _center + (Vector2(place.x + _shift, water - place.y * _up) - _center) * (size_at(place.z) / _base)


func _tone(part: Color) -> Color:
	return Color(part.r, 0.0 if _up > 0.0 else 1.0, part.b)


func _body(pose: HousePose) -> void:
	var size := size_at(pose.at.y) / _base
	var spot := _seen(Vector3(pose.at.x, build.stands - pose.sink, pose.at.y))
	_canvas.draw_set_transform_matrix(Transform2D(Vector2(size, 0.0), Vector2(0.0, size * _up), spot))
	_canvas.draw_texture(build.body, -build.floor_spot, _tone(BODY))
	if pose.dark < 0.5 and pose.flare > -1.0:
		var shine := _tone(LIGHTS + LIGHTS * maxf(pose.flare, 0.0))
		_canvas.draw_texture(build.lights, -build.floor_spot, Color(shine, 1.0 + minf(pose.flare, 0.0)))
	if emblem != null and _up > 0.0:
		_canvas.draw_texture_rect(emblem, Rect2(-emblem.get_width(), -build.wall * 0.7, emblem.get_width() * 2.0, emblem.get_height() * 2.0), false, PLAIN)
	if pose.edge > 0.0 and _up > 0.0:
		_canvas.draw_rect(Rect2(build.deck.x * pose.edge, -build.ridge - 1.0, (build.deck.y - build.deck.x) * pose.edge, 2.0), PLAIN)


func _rings(pose: HousePose) -> void:
	_canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in pose.feet.size():
		if pose.grounds[i] > 0.0:
			continue
		if pose.rests[i] < 0.0:
			_drops(pose.feet[i], -pose.rests[i])
			continue
		var age := pose.rests[i] / RING_LIFE
		if age >= 1.0:
			continue
		var foot := pose.feet[i]
		var color := PLAIN
		for late in RING_LATE:
			if age <= late:
				continue
			color.a = RING_SHINE * (1.0 - age) * (1.0 - age)
			WaterRing.draw(_canvas, _center, water, Vector2(foot.x + _shift, foot.z), lerpf(RING_REACH.x, RING_REACH.y, sqrt(age - late)), color, _base)


func _drops(foot: Vector3, gone: float) -> void:
	for drop in DROPS:
		var falls := maxf(gone - drop.y, 0.0)
		var high := foot.y - BED - DROP_FALL * falls * falls
		if falls > 0.0 and high > 0.0:
			var size := size_at(foot.z) / _base
			_canvas.draw_rect(Rect2(_seen(Vector3(foot.x + drop.x, high, foot.z)), Vector2(1.0, 2.0 + 9.0 * falls) * size), Color(PLAIN, DROP_SHINE))


func _flank(pose: HousePose) -> void:
	if build.flank == null:
		return
	var side := signf(_center.x - pose.at.x - _shift)
	var foot_y := build.stands - pose.sink
	for i in GABLE.size():
		var corner := GABLE[i]
		var out := build.deck.y if corner.y == 0.0 else build.wall
		var high := foot_y + build.ridge * (1.0 - corner.y) if corner.y != 0.5 else foot_y + build.ridge - build.eave
		_corners[i] = _seen(Vector3(pose.at.x + out * side, high, pose.at.y + corner.x * build.depth))
		_corners_uv[i] = Vector2(corner.x, (foot_y + build.ridge - high) / build.ridge)
	if absf(_corners[4].x - _corners[0].x) < 2.0 or signf(_corners[4].x - _corners[0].x) != side:
		return
	_canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	RenderingServer.canvas_item_add_triangle_array(_canvas.get_canvas_item(), GABLE_FAN, _corners, PackedColorArray([_tone(BODY)]), _corners_uv, PackedInt32Array(), PackedFloat32Array(), build.flank.get_rid())


func _legs(pose: HousePose, first: int) -> void:
	for i in 2:
		var side := i * 2.0 - 1.0
		var hip := Vector3(pose.at.x + build.hips * side, build.stands + 4.0 - pose.sink, pose.at.y + (build.depth if first > 0 else 0.0))
		var ankle := pose.feet[first + i] + Vector3(0.0, FOOT.y - BED, 0.0)
		var knee := TwoBone.joint_in_space(hip, ankle, build.upper, build.lower, Vector3(build.knee.x * side, build.knee.y, build.knee.z))
		_foot(ankle, ankle.y - pose.grounds[first + i])
		_bone(build.shin, knee, ankle)
		_bone(build.thigh, hip, knee)


func _bone(art: Texture2D, from: Vector3, to: Vector3) -> void:
	var a := _seen(from)
	var way := _seen(to) - a
	var length := art.get_height() - 2.0 * JOINT
	var across := way.orthogonal().normalized() * (-size_at((from.z + to.z) * 0.5) / _base * build.girth)
	_canvas.draw_set_transform_matrix(Transform2D(across, way / length, a))
	_canvas.draw_texture(art, Vector2(-art.get_width() * 0.5, -JOINT), _tone(BODY))


func _foot(ankle: Vector3, lifted: float) -> void:
	var shown := minf(ankle.y + FOOT.x, FOOT.x + FOOT.y)
	if shown <= 0.0:
		return
	var size := size_at(ankle.z) / _base * build.girth
	var closed := smoothstep(FOOT.y - BED + 2.0, FOOT.y + 10.0, lifted)
	var across := size * lerpf(1.0, CLOSED.x, closed)
	_canvas.draw_set_transform_matrix(Transform2D(Vector2(across, 0.0), Vector2(0.0, size * _up * lerpf(1.0, CLOSED.y, closed)), _seen(ankle)))
	var wide := build.foot.get_width()
	_canvas.draw_texture_rect_region(build.foot, Rect2(-wide * 0.5, -FOOT.x, wide, shown), Rect2(0.0, 0.0, wide, shown), _tone(BODY))
