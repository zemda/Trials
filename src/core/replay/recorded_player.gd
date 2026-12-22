class_name RecordedPlayer
extends RecordedTrack
## finer than the rest, his figure works out its speed from where he was

enum { ANIMATION = POSE, FIGURE }

## the state of the figure in bits that change together
const FIGURE_BITS: Array[int] = [9, 7, 5, 5]


func _init() -> void:
	columns = FIGURE + FIGURE_BITS.size()
	grain = 32.0


func add(player: Player, names: NameTable) -> void:
	var sprite := player.animated_sprite_2d
	var at := rows.size()
	rows.resize(at + columns)
	rows[at + X] = roundi(player.global_position.x * grain)
	rows[at + Y] = roundi(player.global_position.y * grain)
	rows[at + LOOK] = (SHOWN if player.visible and not player.is_dead else 0) | (FLIPPED if sprite.flip_h else 0)
	rows[at + ANIMATION] = names.number_of(sprite.animation)
	var state := FigureState.of(player)
	for i in FIGURE_BITS.size():
		rows[at + FIGURE + i] = state & ((1 << FIGURE_BITS[i]) - 1)
		state >>= FIGURE_BITS[i]


func animation_at(row: int) -> int:
	return rows[row * columns + ANIMATION]


func figure_at(row: int) -> int:
	var state := 0
	for i in range(FIGURE_BITS.size() - 1, -1, -1):
		state = state << FIGURE_BITS[i] | rows[row * columns + FIGURE + i]
	return state
