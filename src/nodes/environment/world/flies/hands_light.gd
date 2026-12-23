class_name HandsLight
extends Node2D
## Light falls down a way while the hands over it are busy. All of it is lit when all of them are.

signal opened

const LIFTING := 0.3
const COMES := 9.0
const GOES := 5.0

@export var hands: Array[BoneHand]
## one for each hand
@export var parts: Array[CanvasItem]

var _was_open := false


func _ready() -> void:
	for part in parts:
		part.modulate.a = 0.0


func _physics_process(delta: float) -> void:
	var is_open := true
	for i in hands.size():
		var now := parts[i].modulate.a
		var wanted := _wanted(hands[i])
		is_open = is_open and wanted == 1.0
		if now != wanted:
			parts[i].modulate.a = move_toward(now, wanted, delta * (COMES if wanted > now else GOES))
	if is_open and not _was_open:
		opened.emit()
	_was_open = is_open


func _wanted(hand: BoneHand) -> float:
	if hand.is_resting():
		return 0.0
	return LIFTING if hand.is_lifting() else 1.0
