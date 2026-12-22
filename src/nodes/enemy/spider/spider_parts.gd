class_name SpiderParts
extends RefCounted
## its parts, laid on its weights, its feet and its silk

enum Part {
	MAIN, LOOSE = 4, PROBE = 8, MAIN_BLOB, LOOSE_BLOB, BEAD, BEAD_MINT, FAR,
	ARM_BEHIND = 21, LIMP_BEHIND, OPEN_BEHIND, TAIL, THORAX, NEAR,
	FANG_FAR = 34, HEAD, FANG, TIP_FAR, TIP, EYES, EYES_MINT, CATCH, BULGE, ARM, LIMP, OPEN, PICTURES,
}

const FEMUR := 14.0
const TIBIA := 17.0
const LINE := 16.0
const TAIL := 12.0
const FANGS := Vector2(2.4, 1.3)
const EYES := Vector2(1.6, -0.9)
## the head of him it carries: from there, half as wide, and as high
const FACE := Vector3(-6.0, 4.0, 2.4)
## each strand: its first part, how many it is made of, its blob
const STRANDS: Array[Vector3i] = [Vector3i(Part.MAIN, 4, Part.MAIN_BLOB), Vector3i(Part.PROBE, 1, -1), Vector3i(Part.LOOSE, 4, Part.LOOSE_BLOB)]

var _figure: CreatureFigure
var _lethal := false
var _out: PackedByteArray = [0, 0, 0]
var _picture := -1
var _behind := -1
var _open := -1
var _bulges := true


func _init(figure: CreatureFigure, lethal: bool) -> void:
	_figure = figure
	_lethal = lethal
	for part: int in [Part.EYES, Part.BEAD_MINT if not lethal else Part.BEAD]:
		_figure.show_part(part, not lethal and part == Part.EYES)
	for part: int in [Part.TIP, Part.TIP_FAR, Part.EYES_MINT]:
		_figure.show_part(part, lethal)
	for k in STRANDS.size():
		_show_strand(k, false)


## lifted is one foot that does something of its own, and how far it is from where it stands
func lay_legs(now: SpiderInput, body: Vector2, along: Vector2, up: Vector2, seat: Transform2D, lifted: int, lift: Vector2) -> void:
	var carried := body - now.place
	var unseated := seat.affine_inverse()
	for i in SpiderLegs.COUNT:
		var hip := SpiderLegRig.hip_at(i, body, along, up)
		var foot := now.feet[i]
		if now.free & 1 << i:
			foot += carried
		if i == lifted:
			foot += lift
		# a knee behind his head would look like an ear of his, there it comes towards us instead
		var knee := unseated * SpiderLegRig.knee(hip, foot, now.bends[i])
		knee.y = maxf(knee.y, -FACE.z - 2.0 * maxf(absf(knee.x - FACE.x) - FACE.y, 0.0))
		knee = seat * knee
		var part := Part.NEAR + 2 * i if i < 4 else Part.FAR + 2 * i - 8
		_figure.span(part, hip, knee, FEMUR)
		_figure.span(part + 1, knee, knee + (foot - knee).limit_length(TIBIA), TIBIA)


func lay_body(body: Vector2, angle: float, tail: Vector2) -> void:
	_figure.place(Part.THORAX, body, angle)
	_figure.span(Part.TAIL, body, tail, TAIL)


## bite is how far the fangs are open, look goes to its eyes
func lay_head(head: Transform2D, bite: float, look: Vector2) -> void:
	_figure.lay(Part.HEAD, head)
	_figure.lay(Part.EYES_MINT if _lethal else Part.EYES, head.translated_local(EYES + look))
	var near := head * Transform2D(0.25 + 0.35 * bite, FANGS)
	var far := head * Transform2D(0.1 - 1.1 * bite, FANGS + Vector2(1.0, -0.4))
	_figure.lay(Part.FANG, near)
	_figure.lay(Part.FANG_FAR, far)
	if _lethal:
		_figure.lay(Part.TIP, near)
		_figure.lay(Part.TIP_FAR, far)


func lay_catch(seat: Transform2D, catch: SpiderCatch) -> void:
	var picture := catch.picture()
	if picture != _picture:
		_picture = picture
		_figure.wear(Part.CATCH, Part.PICTURES + picture)
	_figure.lay(Part.CATCH, seat)
	var bulges := catch.bulge > 0.0
	if bulges != _bulges:
		_bulges = bulges
		_figure.show_part(Part.BULGE, bulges)
	if bulges:
		var out := catch.bulge_at
		out.y *= 0.6 + 0.35 * catch.bulge
		_figure.lay(Part.BULGE, seat.translated_local(out))
	var arm := Part.ARM_BEHIND if catch.behind else Part.ARM
	_figure.span(arm, catch.shoulder, catch.wrist, SpiderCatch.ARM)
	_figure.place(arm + 1 + int(catch.open), catch.wrist, (catch.fingers - catch.wrist).angle())
	_dress_arm(int(catch.behind), int(catch.open))


## tail is where the line leaves its body, that may lag behind where the silk has it
func lay_silk(silk: SpiderSilk, tail: Vector2) -> void:
	for k in STRANDS.size():
		var out := silk.is_on(k)
		var shown := _out[k] == 1
		if not out and not shown:
			continue
		if out:
			_lay_strand(silk, k, tail - silk.to[k] if k == SpiderSilk.MAIN else Vector2.ZERO)
		if out != shown:
			_show_strand(k, out)


func _lay_strand(silk: SpiderSilk, k: int, shift: Vector2) -> void:
	var strand := STRANDS[k]
	var from := silk.from[k]
	# a line that was let go withers up to where it is stuck
	var long := silk.alpha[k]
	var last := from
	for i in strand.y:
		var t := long * (i + 1) / strand.y
		var next := SpiderSilk.point_at(from, silk.mid[k], silk.to[k], t) + shift * t
		_figure.span(strand.x + i, last, next, LINE)
		last = next
	if strand.z >= 0:
		var normal := silk.blob[k]
		_figure.place(strand.z, from, atan2(-normal.x, normal.y))
	else:
		_figure.place(Part.BEAD_MINT if _lethal else Part.BEAD, last)


func _show_strand(k: int, on: bool) -> void:
	_out[k] = int(on)
	var strand := STRANDS[k]
	for i in strand.y:
		_reveal(strand.x + i, on)
	_reveal(strand.z if strand.z >= 0 else Part.BEAD_MINT if _lethal else Part.BEAD, on)


func _reveal(part: int, on: bool) -> void:
	_figure.show_part(part, on)
	if on:
		_figure.cut_part(part)


func _dress_arm(behind: int, open: int) -> void:
	if behind == _behind and open == _open:
		return
	_behind = behind
	_open = open
	for side in 2:
		var arm := Part.ARM_BEHIND if side == 1 else Part.ARM
		_reveal(arm, side == behind)
		_reveal(arm + 1, side == behind and open == 0)
		_reveal(arm + 2, side == behind and open == 1)
