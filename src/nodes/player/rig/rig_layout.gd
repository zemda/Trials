class_name RigLayout
extends RefCounted
## a pose in whole cells. each leg counts them from its foot and a gripping arm from its hand, so those do not jitter

const HEAD_SIZE := Vector2(24.0, 16.0)
const HEART_ROWS := 8
const TORSO_LEAST := 4
const TORSO_MOST := 48
const HEART_LEFT := -5.0
const EYE := 4
## from the middle of the head, for a figure facing us
const EYE_LEFTS: Array[float] = [-6.0, 2.0]
const EYE_ROW := 8
## how far to the side of the head an eye can be seen
const FACE := 8
const EYE_SEEN := 2
const OUTLINE := 2
const ARM_WIDTH := 4
## how far from its resting place a hand still counts as hanging
const HAND_SLACK := 1.3
const HIDDEN_SLACK := 2.6
const HAND_REST := Vector2(2.0, 4.0)
## a far hand this close to the middle of the torso is behind it
const BEHIND := 8.5
## how far a planted foot may be from under its hip to be drawn standing
const FOOT_SLACK := 2.2
const THIGH_WIDTH := 6
const FOOT_WIDTH := 4


class Limb:
	const MOST := 96
	const SECTIONS := 3
	## world place its cells count from
	var origin := Vector2.ZERO
	## top left cell of the brush at every step, from the joint out
	var cells := PackedVector2Array()
	var count := 0
	## of the brush at the joint, one thinner with every section
	var width := 0
	## first step of each section, and the end
	var starts := PackedInt32Array([0, 0, 0, 0])
	## drawn as in the old idle frame
	var resting := false
	var hidden := false

	func _init() -> void:
		cells.resize(MOST)

	func trace(root: Vector2, joint: Vector2, tip: Vector2, brush: int, thinner := 0) -> void:
		var half := Vector2.ONE * brush * 0.5
		var from := ((root - origin) / RigPose.CELL - half).round()
		var bend := ((joint - origin) / RigPose.CELL - half).round()
		var to := ((tip - origin) / RigPose.CELL - half).round()
		var upper := maxf(absf(bend.x - from.x), absf(bend.y - from.y))
		var lower := maxf(absf(to.x - bend.x), absf(to.y - bend.y))
		count = mini(int(upper + lower) + 1, MOST)
		width = brush
		var knee := mini(int(upper), count)
		for i in knee:
			cells[i] = from.lerp(bend, i / upper).round()
		lower = maxf(lower, 1.0)
		for i in range(knee, count):
			cells[i] = bend.lerp(to, (i - upper) / lower).round()
		for section in range(1, SECTIONS + 1):
			starts[section] = count
		if thinner > 0:
			_taper(thinner)

	func clear(shoulder: Vector2) -> void:
		count = 0
		starts.fill(0)
		cells[0] = shoulder

	func _taper(by: int) -> void:
		var last := maxi(count - 1, 1)
		for section in range(1, by + 1):
			starts[section] = mini(floori((section - 0.5) * last / by) + 1, count)
		# two cells thinner is one cell in from the left and the top
		for i in range(starts[2], count):
			cells[i] += Vector2.ONE


## lines the cells up with a grid fixed in the world instead of moving with the body
var world_grid := false
var origin := Vector2.ZERO
## top left cell of the head
var head := Vector2.ZERO
## x of the torso per row, from the chin down
var torso_top := 0
var torso := PackedInt32Array()
var torso_rows := 0
var heart_top := 0
var heart_shift := 0
## visible part of each eye, from the head
var eyes: Array[Rect2] = [Rect2(), Rect2()]
var eyes_shut := false
var arms: Array[Limb] = [Limb.new(), Limb.new()]
var legs: Array[Limb] = [Limb.new(), Limb.new()]
var near := 0
## the arms go up behind the head
var hanging := false


func _init() -> void:
	torso.resize(TORSO_MOST)


func read(pose: RigPose) -> void:
	var points := pose.points
	origin = points[RigPose.ROOT]
	if world_grid:
		origin.x = floorf(origin.x / RigPose.CELL) * RigPose.CELL
	near = 0 if pose.yaw >= 0.0 else 1
	hanging = pose.arms_up
	var chin := (points[RigPose.HEAD] - origin) / RigPose.CELL
	var chest := (points[RigPose.CHEST] - origin) / RigPose.CELL
	head = chin.round() - Vector2(HEAD_SIZE.x * 0.5, HEAD_SIZE.y)
	_read_torso(pose.yaw, chin, chest, (points[RigPose.HIPS] - origin) / RigPose.CELL)
	_read_face(pose)
	for side in 2:
		_read_arm(pose, side, chest.x)
		_read_leg(pose, side)


func _read_torso(yaw: float, chin: Vector2, chest: Vector2, hips: Vector2) -> void:
	heart_top = roundi(chest.y)
	torso_top = mini(roundi(chin.y), heart_top)
	torso_rows = mini(maxi(roundi(hips.y), heart_top + TORSO_LEAST) - torso_top, TORSO_MOST)
	for i in torso_rows:
		var down := inverse_lerp(chest.y, hips.y, torso_top + i + 0.5)
		torso[i] = roundi(lerpf(chest.x, hips.x, down) if down > 0.0 else lerpf(chest.x, chin.x, minf(-down, 1.0)))
	var turn := absf(yaw)
	heart_shift = roundi(HEART_LEFT + signf(yaw) * (2.0 * turn if turn < 0.5 else 4.0 * turn - 1.0))


func _read_face(pose: RigPose) -> void:
	eyes_shut = pose.eyes_shut
	var aside := 4.0 * pose.yaw + pose.eyes.x
	var row := EYE_ROW + roundi(pose.eyes.y)
	for side in 2:
		var left := clampi(roundi(EYE_LEFTS[side] + aside), EYE_SEEN - EYE - FACE, FACE - EYE_SEEN)
		var from := maxi(left, -FACE)
		eyes[side] = Rect2(from + HEAD_SIZE.x * 0.5, row, maxi(mini(left + EYE, FACE) - from, 0), EYE)


func _read_arm(pose: RigPose, side: int, chest_x: float) -> void:
	var arm := arms[side]
	var shoulder := pose.points[RigPose.SHOULDER_L + side]
	var hand := pose.points[RigPose.HAND_L + side]
	var gripping := pose.gripping[side] == 1
	arm.origin = hand if gripping else origin
	var at := (hand - origin) / RigPose.CELL
	arm.hidden = side != near and absf(at.x - chest_x) < BEHIND and at.y > torso_top and at.y < torso_top + torso_rows
	var rest := Vector2(HAND_REST.x if side == 1 else -HAND_REST.x, HAND_REST.y)
	var off := (at - (shoulder - origin) / RigPose.CELL).distance_to(rest)
	arm.resting = not gripping and off < (HIDDEN_SLACK if arm.hidden else HAND_SLACK)
	# with the arms up the near one runs into the shoulder even while it rests
	var traced := not arm.resting or (hanging and side == near)
	if not traced or (arm.hidden and not gripping):
		arm.clear(((shoulder - origin) / RigPose.CELL - Vector2.ONE * ARM_WIDTH * 0.5).round())
	else:
		arm.trace(shoulder, pose.points[RigPose.ELBOW_L + side], hand, ARM_WIDTH)


func _read_leg(pose: RigPose, side: int) -> void:
	var leg := legs[side]
	var hip := pose.points[RigPose.HIP_L + side]
	var foot := pose.points[RigPose.FOOT_L + side]
	var width := leg_width(pose.yaw, side)
	leg.resting = pose.planted[side] == 1 and absf(foot.x - hip.x) < FOOT_SLACK * RigPose.CELL
	var thinner := width - FOOT_WIDTH if width == THIGH_WIDTH and not leg.resting else 0
	leg.origin = foot + Vector2(0.5 * (width % 2), 0.0) * RigPose.CELL
	var ankle := foot - Vector2(0.0, OUTLINE + (width - thinner) * 0.5) * RigPose.CELL
	leg.trace(hip, pose.points[RigPose.KNEE_L + side], ankle, width, thinner)


## the leg towards us is the wide one, as in the old sprite
static func leg_width(yaw: float, side: int) -> int:
	var turn := clampf(yaw, -0.5, 0.5) * 2.0
	return 5 + roundi(turn if side == 0 else -turn)
