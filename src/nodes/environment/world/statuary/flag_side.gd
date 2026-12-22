class_name FlagSide
extends Node
## Child of a flag: which way he looks when he gets up there again.

@export_range(-1, 1, 2) var side := -1


static func at(flag: Node, otherwise: int) -> int:
	if flag != null:
		for child in flag.get_children():
			if child is FlagSide:
				return (child as FlagSide).side
	return otherwise
