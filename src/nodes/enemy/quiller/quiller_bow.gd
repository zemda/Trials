class_name QuillerBow
extends RefCounted

const Part := QuillerBody.Part
const Weight := QuillerBody.Weight
const GRIP := 10.5
const REST := 4.0
const DRAWN := GRIP + QuillerBolts.LONG - Quiller.TIP
const LIMB := Vector2(11.6, 4.0)
const BENT := Vector2(0.08, 0.34)
const THREAD := 10.0
const HELD := 0.22
const GIVES := 0.5
const OUT := 0.62
const LAID := 0.84
const STRAINS := 1.4
const COMES_OUT := 6.0
const HOLD := 8.5
const RAISES := 0.3

var line := Vector2.RIGHT
var raised := 0.0
var flies := 5.67
var leaves := 0
var grip := Vector2.ZERO
var way := Vector2.RIGHT
var bend := 0.0
var work := 0.0
var hand := Vector2.ZERO
var holds := false
var bolt := Vector2.ZERO
var bolt_way := Vector2.RIGHT

var _figure: CreatureFigure


func _init(figure: CreatureFigure) -> void:
	_figure = figure
	_figure.show_part(Part.HELD, false)


func nock() -> Vector2:
	return grip - way * lerpf(REST, DRAWN, bend)


func pull(shiver: float) -> float:
	if work < GIVES:
		return STRAINS * smoothstep(HELD, GIVES, work) + shiver * smoothstep(HELD, HELD + 0.1, work)
	return lerpf(STRAINS, COMES_OUT, smoothstep(GIVES, OUT, work))


func draw_share() -> float:
	return smoothstep(LAID, 1.0, work)


func hold(place: Vector2, weights: Weights, body: QuillerBody, bolts: QuillerBolts, aims: bool, delta: float) -> void:
	var at := weights.at
	var turn := at[Weight.TURN].y
	raised = minf(raised + delta / RAISES, 1.0) if aims else 1.0 if leaves > 0 else 0.0
	var turned := at[Weight.STRING].x
	var loose := Vector2(cos(turned) * turn, sin(turned) - 0.8 * (1.0 - absf(turn)))
	var share := smoothstep(0.0, 1.0, raised)
	way = loose.lerp(line, share).normalized()
	grip = place + at[Weight.BOW].lerp(Quiller.MUZZLE + line * GRIP, share)
	bend = draw_share() + at[Weight.STRING].y
	if share > 0.0:
		weights.at[Weight.BOW] = grip - place
		weights.rate[Weight.BOW] = Vector2.ZERO
		weights.at[Weight.STRING].x = atan2(way.y, way.x * body.side)
	if leaves > 0:
		hand = place + at[Weight.HAND]
		_send_off(place, weights)
	else:
		carry(bolts, body, turn, place + at[Weight.HAND])


func _send_off(place: Vector2, weights: Weights) -> void:
	var last := ceili(Quiller.TIP / flies)
	var gone := leaves - 1
	if gone > last:
		leaves = 0
		bend = 0.0
		weights.rate[Weight.STRING].y = -26.0
		weights.rate[Weight.BOW] = line * 70.0
		show_bolt(false)
		return
	var tip := lerpf(Quiller.TIP, last * flies, (float(gone) / last) ** 2.0)
	bend = maxf((GRIP - REST + QuillerBolts.LONG - tip) / (DRAWN - REST), 0.0)
	lay_bolt(place + Quiller.MUZZLE + line * tip, line)
	leaves += 1


func carry(bolts: QuillerBolts, body: QuillerBody, turned: float, idle: Vector2) -> void:
	show_bolt(bolts.in_hand)
	if work <= 0.0:
		hand = idle
		return
	var shoulder := body.shoulder(turned)
	var shaft := bolts.point - bolts.way * HOLD
	if work < OUT:
		hand = _swing(shoulder, idle, shaft, turned, smoothstep(0.0, HELD, work))
		lay_bolt(bolts.point, bolts.way)
		return
	var share := smoothstep(OUT, LAID, work)
	hand = _swing(shoulder, shaft, nock(), turned, share)
	hand.y = maxf(hand.y, bolts.roof + 1.0)
	var toward := Vector2.from_angle(lerp_angle(bolts.way.angle(), way.angle(), share))
	lay_bolt(hand + toward * lerpf(HOLD, QuillerBolts.LONG, share), toward)


func _swing(shoulder: Vector2, from: Vector2, to: Vector2, turned: float, share: float) -> Vector2:
	var mirror := Vector2(-1.0 if turned < 0.0 else 1.0, 1.0)
	var a := (from - shoulder) * mirror
	var b := (to - shoulder) * mirror
	var arc := shoulder + Vector2.from_angle(lerpf(_over(a), _over(b), share)) * mirror * lerpf(a.length(), b.length(), share)
	return from.lerp(to, share).lerp(arc, minf(absf(turned), 1.0))


func _over(arm: Vector2) -> float:
	return wrapf(arm.angle(), -1.25 * PI, 0.75 * PI)


func show_bolt(on: bool) -> void:
	if on != holds:
		holds = on
		_figure.show_part(Part.HELD, on)


func lay_bolt(point: Vector2, toward: Vector2) -> void:
	bolt = point
	bolt_way = toward
	_figure.span(Part.HELD, point, point - toward * QuillerBolts.LONG, QuillerBolts.LONG)
	_figure.lay(Part.POINT, Transform2D(toward.angle(), point - toward))


func lay() -> void:
	var up := way.orthogonal()
	var middle := nock()
	var turned := lerpf(BENT.x, BENT.y, bend)
	for i in 2:
		var out := up if i == 0 else -up
		var along := out * cos(turned) - way * sin(turned)
		var back := -way * cos(turned) - out * sin(turned)
		_figure.lay(Part.LIMB + i, Transform2D(along, back, grip))
		_figure.span(Part.LOW_STRING if i == 1 else Part.STRING, grip + along * LIMB.x + back * LIMB.y, middle, THREAD)
