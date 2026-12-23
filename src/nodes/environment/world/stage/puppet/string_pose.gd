class_name StringPose
extends RefCounted

const END := StringTail.STICKS + 2

var tie := Vector2.ZERO
var length := 0.0
var strand := 0.0
var held := 0.0
var taken := 0.0
var end := PackedVector2Array()
var lean := 0.0
var bow := 0.0
var shake := 0.0
var pull := 0.0
var edge := Vector2.ZERO
var side := 0.0
var bent := 0.0


func _init() -> void:
	end.resize(END)


func copy_from(other: RefCounted) -> void:
	blend(other, other, 0.0)


func blend(a: RefCounted, b: RefCounted, t: float) -> void:
	tie = a.tie.lerp(b.tie, t)
	length = lerpf(a.length, b.length, t)
	strand = lerpf(a.strand, b.strand, t)
	held = lerpf(a.held, b.held, t)
	taken = lerpf(a.taken, b.taken, t)
	var from: PackedVector2Array = a.end
	var to: PackedVector2Array = b.end
	for i in END:
		end[i] = from[i].lerp(to[i], t)
	lean = lerpf(a.lean, b.lean, t)
	bow = lerpf(a.bow, b.bow, t)
	shake = lerpf(a.shake, b.shake, t)
	pull = lerpf(a.pull, b.pull, t)
	edge = b.edge if b.bent > 0.0 else a.edge
	side = b.side if b.bent > 0.0 else a.side
	bent = lerpf(a.bent, b.bent, t)


func carry(by: Vector2) -> void:
	tie += by
	strand += by.x
	for i in END:
		end[i] += by
