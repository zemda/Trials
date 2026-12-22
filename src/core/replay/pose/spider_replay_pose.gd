class_name SpiderReplayPose
extends ReplayPose

const ANGLE_SCALE: float = 512.0 / TAU
const UNIT_SCALE: float = 255.0
const BEND_SCALE: float = 16.0
const BLOB_SCALE: float = 64.0
const HEAD_FIELDS: int = 8
const LEG_FIELDS: int = 3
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


func write(row: PackedInt32Array, at: int, _names: NameTable) -> void:
	var pose := _pose
	pose.capture(_spider)
	_put_vec(row, at, pose.hub, POS_SCALE)
	row[at + 2] = roundi(pose.angle * ANGLE_SCALE)
	row[at + 3] = roundi(pose.facing)
	row[at + 4] = int(pose.tense)
	row[at + 5] = roundi(pose.glow * UNIT_SCALE)
	_put_vec(row, at + 6, pose.look, POS_SCALE)
	at += HEAD_FIELDS
	for i in SpiderLegs.COUNT:
		_put_vec(row, at, pose.feet[i] - pose.hub, POS_SCALE)
		row[at + 2] = roundi(pose.sides[i] * BEND_SCALE)
		at += LEG_FIELDS
	for k in SpiderSilk.COUNT:
		_put_vec(row, at, pose.silk_from[k], POS_SCALE)
		_put_vec(row, at + 2, pose.silk_mid[k], POS_SCALE)
		_put_vec(row, at + 4, pose.silk_to[k], POS_SCALE)
		row[at + 6] = roundi(pose.silk_alpha[k] * UNIT_SCALE)
		row[at + 7] = pose.silk_bead[k]
		_put_vec(row, at + 8, pose.silk_blob[k], BLOB_SCALE)
		at += SILK_FIELDS


func build_copy(root: Node2D) -> void:
	_lethal = _spider.lethal
	_visual = SpiderVisual.new()
	root.add_child(_visual)


func apply(rows: PackedInt32Array, at: int, _names: NameTable) -> void:
	var pose := _pose
	pose.hub = _vec(rows, at, POS_SCALE)
	pose.angle = rows[at + 2] / ANGLE_SCALE
	pose.facing = rows[at + 3]
	pose.tense = rows[at + 4] != 0
	pose.glow = rows[at + 5] / UNIT_SCALE
	pose.look = _vec(rows, at + 6, POS_SCALE)
	at += HEAD_FIELDS
	var along := Vector2.from_angle(pose.angle)
	var up := Vector2(along.y, -along.x)
	for i in SpiderLegs.COUNT:
		pose.hips[i] = SpiderLegRig.hip_at(i, pose.hub, along, up)
		pose.feet[i] = pose.hub + _vec(rows, at, POS_SCALE)
		pose.sides[i] = rows[at + 2] / BEND_SCALE
		at += LEG_FIELDS
	for k in SpiderSilk.COUNT:
		pose.silk_from[k] = _vec(rows, at, POS_SCALE)
		pose.silk_mid[k] = _vec(rows, at + 2, POS_SCALE)
		pose.silk_to[k] = _vec(rows, at + 4, POS_SCALE)
		pose.silk_alpha[k] = rows[at + 6] / UNIT_SCALE
		pose.silk_bead[k] = rows[at + 7]
		pose.silk_blob[k] = _vec(rows, at + 8, BLOB_SCALE)
		at += SILK_FIELDS
	_visual.replay(pose, _lethal)


static func _put_vec(row: PackedInt32Array, at: int, v: Vector2, scale: float) -> void:
	row[at] = roundi(v.x * scale)
	row[at + 1] = roundi(v.y * scale)


static func _vec(rows: PackedInt32Array, at: int, scale: float) -> Vector2:
	return Vector2(rows[at], rows[at + 1]) / scale
