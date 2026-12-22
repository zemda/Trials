class_name WardGesture
extends Node
## ducks and throws the free arms out while the ring is up

@export var duck := 2.6
## cells
@export var hands: Array[Vector2] = [Vector2(6.4, -2.6), Vector2(-6.4, -2.6)]


func apply(intent: RigIntent, input: MotionInput, body: RigBody) -> void:
	if not input.warding:
		return
	intent.crouch += duck
	intent.hand_follow = 14.0
	intent.hand_damping = 0.5
	for i in 2:
		if intent.gripping[i] == 0:
			RigMode.place_hand(intent, body, i, hands[i])
