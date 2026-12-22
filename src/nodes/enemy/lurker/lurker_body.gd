class_name LurkerBody
extends RefCounted
## its parts, hung on its hands, its chain and its weights

## place of the head from the chest, then pairs: look and jaw, how long the arms are, mint and breath, pull of the legs, turn of the head and sway of the hair
enum Weight { HEAD, FACE, ARMS, LATE, LEGS, TURN }
enum Part {
	GROWN_TUFT, GROWN_UP, GROWN_LOW, ROOTS, HIND_THIGH, HIND_SHIN, HIND_FOOT, TORSO, FORE_THIGH, FORE_SHIN, FORE_FOOT,
	FREE_TUFT, FREE_UP, FREE_LOW, FINGERS, HAND, NECK, MANE, JAW, LUMP, SKULL, EYE,
}

const ARM := 8.8
const THIGH := 6.0
const SHIN := 6.0
const TORSO := 9.6
const NECK := 5.0
const WRIST := Vector2(0.0, 2.4)
## from where its skull sits on the neck
const MOUTH := Vector2(9.0, 2.6)
const HINGE := Vector2(-0.6, 0.6)
const SOCKET := Vector2(2.5, -2.0)
## how far a shoulder gives (px)
const GIVES := 4.0

var _figure: CreatureFigure


func _init(figure: CreatureFigure) -> void:
	_figure = figure


func lay(p: PackedVector2Array, at: PackedVector2Array, hands: Array[Grip], side: float) -> void:
	var chest := p[LurkerChain.CHEST]
	var hips := p[LurkerChain.HIPS]
	var up := (chest - hips).normalized()
	var across := up.orthogonal() * -1.0
	var turn := at[Weight.TURN].x
	var way := 1.0 if turn >= 0.0 else -1.0
	var hair := clampf(at[Weight.TURN].y, -1.0, 1.0)
	for i in 2:
		var first := Part.GROWN_TUFT if i == 0 else Part.FREE_TUFT
		var out := side * (-1.0 if i == 0 else 1.0)
		var hand := hands[i].position
		var wrist := hand + WRIST if hands[i].holds else hand
		var shoulder := chest + up * 1.6 + across * 2.2 * out
		shoulder = shoulder.move_toward(wrist, clampf(shoulder.distance_to(wrist) - 2.0 * ARM, 0.0, GIVES))
		var elbow := TwoBone.joint(shoulder, wrist, ARM, ARM, Vector2(out, 0.3))
		_figure.place(first, elbow, hair)
		_figure.span(first + 1, shoulder, elbow, ARM)
		_figure.span(first + 2, elbow, wrist, ARM)
		if i == 0:
			_figure.place(Part.ROOTS, hand)
		else:
			_figure.place(Part.FINGERS, hand)
			_figure.place(Part.HAND, wrist, (wrist - elbow).angle())
			_figure.show_part(Part.FINGERS, hands[1].holds)
			_figure.show_part(Part.HAND, not hands[1].holds)
	_leg(Part.HIND_THIGH, hips - across * 1.0 * way, p[LurkerChain.KNEE_HIND], p[LurkerChain.FOOT_HIND], way)
	_leg(Part.FORE_THIGH, hips + across * 1.0 * way, p[LurkerChain.KNEE_FORE], p[LurkerChain.FOOT_FORE], way)
	_figure.span(Part.TORSO, chest, hips, TORSO)
	var head := chest + at[Weight.HEAD]
	_figure.span(Part.NECK, chest + up * 1.5, head, NECK)
	_figure.place(Part.MANE, chest + up * 3.0, hair, Vector2(way, 1.0))
	_lay_head(head, at, turn, way, hair)


func _leg(first: int, hip: Vector2, knee: Vector2, foot: Vector2, way: float) -> void:
	_figure.span(first, hip, knee, THIGH)
	_figure.span(first + 1, knee, foot, SHIN)
	_figure.place(first + 2, foot, (foot - knee).angle() - 0.5 * way)


func _lay_head(head: Vector2, at: PackedVector2Array, turn: float, way: float, hair: float) -> void:
	var skull := Transform2D(at[Weight.FACE].x * way, Vector2(way * maxf(absf(turn), 0.5), 1.0), 0.0, head)
	var mint := at[Weight.LATE].x
	_figure.lay(Part.SKULL, skull)
	_figure.lay(Part.JAW, skull * Transform2D(maxf(at[Weight.FACE].y, 0.0), HINGE))
	_figure.place(Part.LUMP, skull * MOUTH, 0.0, Vector2.ONE * maxf(mint, 0.01))
	_figure.lay(Part.EYE, skull.translated_local(SOCKET))
	_figure.show_part(Part.LUMP, mint > 0.3)
	_figure.show_part(Part.EYE, mint > 0.3)
