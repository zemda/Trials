class_name StringPose
extends RefCounted
## one tick of a puppet's string

## its lower end while it is tight
var tie := Vector2.ZERO
## x of the middle of his back
var back := 0.0
## x of the strand over him, or in his hands
var strand := 0.0
## px of it that hang under him
var loose := 0.0
## 1 while he holds it
var held := 0.0
## how far its upper end, its middle and the loop are off (px)
var lean := 0.0
var bow := 0.0
var sway := 0.0
var shake := 0.0
## how far up on it the pull is (px)
var pull := 0.0
## the edge it runs over, the open side of it, and 1 while it lies on it
var edge := Vector2.ZERO
var side := 0.0
var bent := 0.0


func copy_from(other: RefCounted) -> void:
	blend(other, other, 0.0)


func blend(a: RefCounted, b: RefCounted, t: float) -> void:
	tie = a.tie.lerp(b.tie, t)
	back = lerpf(a.back, b.back, t)
	strand = lerpf(a.strand, b.strand, t)
	loose = lerpf(a.loose, b.loose, t)
	held = lerpf(a.held, b.held, t)
	lean = lerpf(a.lean, b.lean, t)
	bow = lerpf(a.bow, b.bow, t)
	sway = lerpf(a.sway, b.sway, t)
	shake = lerpf(a.shake, b.shake, t)
	pull = lerpf(a.pull, b.pull, t)
	edge = b.edge if b.bent > 0.0 else a.edge
	side = b.side if b.bent > 0.0 else a.side
	bent = lerpf(a.bent, b.bent, t)


func carry(by: Vector2) -> void:
	tie += by
	back += by.x
	strand += by.x
