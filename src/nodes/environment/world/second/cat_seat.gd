class_name CatSeat
extends Marker2D
## a place where the cat of the ship sits down, one after the other as they stand in the scene. On a piece that flies it rides along

const GROUP := &"cat_seats"

## px above the ground, for a rail or a stone
@export var height := 0.0
## it may be here already when he comes, as long as he saw neither it nor this place
@export var is_first := false
## ticks its room has to have behind it before the cat goes there, for a way that opens late
@export var not_before := 0

var _clock: RoomClock
var _piece: WreckPiece


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_clock = RoomClock.around(self)
	if _clock != null:
		_find_piece.call_deferred()


func is_open() -> bool:
	return not_before == 0 or _clock.ticks >= not_before


## where it is so many ticks of air from now
func place(ahead: int) -> Vector2:
	var spot := global_position - Vector2(0.0, height)
	if _piece == null:
		return spot
	return spot + _piece.position_at(maxi(_clock.ticks + ahead, 0)) - _piece.position_at(0)


func _find_piece() -> void:
	var feet := Rect2(global_position - Vector2(2.0, 4.0), Vector2(4.0, 4.0))
	for piece in _clock.pieces:
		if piece.carries(feet):
			_piece = piece
