class_name SpiderReplayPose
extends ReplayPose

const ANGLE_SCALE: float = 1024.0
const UNIT_SCALE: float = 255.0
const BLOB_SCALE: float = 64.0
const HEAD_FIELDS: int = 8
const LEG_FIELDS: int = 5
const SILK_FIELDS: int = 10
const STRIDE: int = HEAD_FIELDS + SpiderLegs.COUNT * LEG_FIELDS + SpiderSilk.COUNT * SILK_FIELDS

var _spider: Spider
var _visual: SpiderVisual
var _lethal: bool = false
var _pose := SpiderVisual.Pose.new()


func _init(spider: Spider) -> void:
	_spider = spider


func stride() -> int:
	return STRIDE


func read(_textures: TextureTable) -> PackedInt32Array:
	var pose := SpiderVisual.Pose.new()
	pose.capture(_spider)
	var values := PackedInt32Array()
	values.resize(STRIDE)
	var hub := pose.hub
	_put_vec(values, 0, hub, POS_SCALE)
	values[2] = roundi(pose.angle * ANGLE_SCALE)
	values[3] = roundi(pose.facing)
	values[4] = int(pose.tense)
	values[5] = roundi(pose.glow * UNIT_SCALE)
	_put_vec(values, 6, pose.look, POS_SCALE)
	var at := HEAD_FIELDS
	for i in SpiderLegs.COUNT:
		_put_vec(values, at, pose.hips[i] - hub, POS_SCALE)
		_put_vec(values, at + 2, pose.feet[i] - hub, POS_SCALE)
		values[at + 4] = roundi(pose.sides[i] * UNIT_SCALE)
		at += LEG_FIELDS
	for k in SpiderSilk.COUNT:
		_put_vec(values, at, pose.silk_from[k], POS_SCALE)
		_put_vec(values, at + 2, pose.silk_mid[k], POS_SCALE)
		_put_vec(values, at + 4, pose.silk_to[k], POS_SCALE)
		values[at + 6] = roundi(pose.silk_alpha[k] * UNIT_SCALE)
		values[at + 7] = pose.silk_bead[k]
		_put_vec(values, at + 8, pose.silk_blob[k], BLOB_SCALE)
		at += SILK_FIELDS
	return values


func build_copy(root: Node2D) -> void:
	_lethal = _spider.lethal
	_visual = SpiderVisual.new()
	root.add_child(_visual)


func apply(values: PackedInt32Array, offset: int, _textures: TextureTable) -> void:
	var pose := _pose
	var hub := _vec(values, offset, POS_SCALE)
	pose.hub = hub
	pose.angle = values[offset + 2] / ANGLE_SCALE
	pose.facing = values[offset + 3]
	pose.tense = values[offset + 4] != 0
	pose.glow = values[offset + 5] / UNIT_SCALE
	pose.look = _vec(values, offset + 6, POS_SCALE)
	var at := offset + HEAD_FIELDS
	for i in SpiderLegs.COUNT:
		pose.hips[i] = hub + _vec(values, at, POS_SCALE)
		pose.feet[i] = hub + _vec(values, at + 2, POS_SCALE)
		pose.sides[i] = values[at + 4] / UNIT_SCALE
		at += LEG_FIELDS
	for k in SpiderSilk.COUNT:
		pose.silk_from[k] = _vec(values, at, POS_SCALE)
		pose.silk_mid[k] = _vec(values, at + 2, POS_SCALE)
		pose.silk_to[k] = _vec(values, at + 4, POS_SCALE)
		pose.silk_alpha[k] = values[at + 6] / UNIT_SCALE
		pose.silk_bead[k] = values[at + 7]
		pose.silk_blob[k] = _vec(values, at + 8, BLOB_SCALE)
		at += SILK_FIELDS
	_visual.replay(pose, _lethal)


static func _put_vec(values: PackedInt32Array, at: int, v: Vector2, scale: float) -> void:
	values[at] = roundi(v.x * scale)
	values[at + 1] = roundi(v.y * scale)


static func _vec(values: PackedInt32Array, at: int, scale: float) -> Vector2:
	return Vector2(values[at], values[at + 1]) / scale
