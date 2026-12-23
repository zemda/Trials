class_name PieceDress
extends KitDress
## a piece that looks the same in every kit

@export var art: Texture2D


func texture(_classic: Texture2D) -> Texture2D:
	return art
