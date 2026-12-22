extends RigMode
## the front hand holds on until it slid too far and grips anew, the front foot braces, the other arm and leg hang off

@export var hand_reach := 14.0
## the grip over the shoulder, and how far he slides before he takes a new one (px)
@export var hand_above := 2.0
@export var hand_slack := 4.0
## the limbs away from the wall (cells)
@export var free_hand := Vector2(-4.5, 2.5)
@export var free_foot := Vector2(-2.0, 8.6)

var _hold := Vector2.INF


func _enter() -> void:
	_hold = Vector2.INF


func pose(intent: RigIntent, input: MotionInput, body: RigBody, _delta: float) -> void:
	intent.facing = input.wall
	intent.turn = 1.0
	intent.hand_follow = 16.0
	var shoulder := body.shoulder(intent, 0)
	if _hold == Vector2.INF or absf(shoulder.y - hand_above - _hold.y) > hand_slack:
		var from := shoulder - Vector2(0.0, hand_above + signf(input.velocity.y) * hand_slack * 0.5)
		var wall := (host as PlayerRig).probe.wall_at(from, input.wall * hand_reach)
		_hold = Vector2(wall - input.wall * 1.5, from.y) if is_finite(wall) else Vector2.INF
	if _hold != Vector2.INF:
		intent.hands[0] = _hold
		intent.gripping[0] = int(body.arms.hands[intent.side_of(0)].distance_to(_hold) < 1.5)
	place_hand(intent, body, 1, free_hand)
	intent.feet = RigIntent.Feet.FREE
	intent.foot_follow = 8.0
	var hip := body.hip(intent, 0)
	var out := absf(input.position.x + input.wall * RigBody.HALF_WIDTH - hip.x) - 2.0
	intent.foot_targets[0] = Vector2(out, 6.0 * RigPose.CELL)
	intent.foot_targets[1] = free_foot * RigPose.CELL
