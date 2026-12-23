class_name ChapelPose
extends HousePose

const LEGS := 4

var drop := 0.0
var lean := 0.0
var walked := 0.0
# of the front wall that falls
var opens := 0.0
# 1 when he is in her and her near wall is gone
var inside := 0.0
# seconds since a foot of hers came down
var breath := LONG_AGO
var lame := 0
var torn := false
# seconds since each knee went
var fell := PackedFloat32Array([LONG_AGO, LONG_AGO, LONG_AGO, LONG_AGO])


func read(chapel: Chapel) -> void:
	at = Vector2(chapel.global_position.x, 0.0)
	drop = chapel.drop
	walked = chapel.gait.walked
	opens = chapel.nave.opens()
	breath = chapel.since_trod
	lame = chapel.broken
	torn = chapel.count() == Chapel.GONE
	for i in LEGS:
		var foot := chapel.gait.feet[i]
		feet[i] = foot.at - Vector3(walked - at.x, 0.0, 0.0)
		rests[i] = -foot.progress() if foot.swings else foot.rests


func since_torn() -> float:
	return minf(minf(fell[0], fell[1]), minf(fell[2], fell[3])) if torn else LONG_AGO


func copy_from(other: HousePose) -> void:
	super(other)
	_take(other as ChapelPose, other as ChapelPose, 1.0)


func blend(a: HousePose, b: HousePose, t: float) -> void:
	super(a, b, t)
	_take(a as ChapelPose, b as ChapelPose, t)


func _take(a: ChapelPose, b: ChapelPose, t: float) -> void:
	drop = lerpf(a.drop, b.drop, t)
	lean = lerpf(a.lean, b.lean, t)
	walked = lerpf(a.walked, b.walked, t)
	opens = lerpf(a.opens, b.opens, t)
	inside = lerpf(a.inside, b.inside, t)
	breath = b.breath
	lame = b.lame
	torn = b.torn
	for i in LEGS:
		fell[i] = lerpf(a.fell[i], b.fell[i], t)
