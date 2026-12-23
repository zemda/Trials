class_name WellHand
extends Node
## The hand has heard the church behind the gate. It strikes where that has come to rest, him in the take, his old self after it.
## As long as he is in the church and it has missed him, it comes again. His old self comes back once it is gone.

@export var stage: TakeStage
@export var hand: BoneHand
@export var church: WalkingChurch
@export var gate: StageGate
@export var mark: BodyMark
## s behind the gate until its shadow comes, for him it waits until he stands
@export var waits := 0.5

var _time := 0.0
var _has_struck := false


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	stage.began.connect(reset)
	hand.struck.connect(_on_struck)
	hand.lifted.connect(stage.cast.let_on)


func reset() -> void:
	_listen()
	hand.reset()
	hand.mark = null if stage.cast.knows_anyone() else mark


func _physics_process(delta: float) -> void:
	if _has_struck:
		return
	var at := _behind_the_gate()
	_time = _time + delta if not is_nan(at) else 0.0
	if _time >= waits and hand.is_resting():
		_has_struck = true
		hand.strike(Vector2(at, gate.global_position.y))


## x of who wears the church there, none is not a number
func _behind_the_gate() -> float:
	if not church.is_here:
		return NAN
	var at := stage.player.global_position.x
	if stage.cast.knows_anyone():
		var puppet := stage.cast.puppets[0]
		if puppet.is_held or not puppet.figure.visible:
			return NAN
		at = puppet.global_position.x
	elif not church.is_worn or absf(stage.player.velocity.x) > 30.0:
		return NAN
	var has_turned := stage.cast.knows_anyone()
	return at if (at - gate.global_position.x) * (-1.0 if has_turned else 1.0) > gate.falls_behind else NAN


func _on_struck(_at: Vector2) -> void:
	if not stage.cast.knows_anyone() and not mark.is_struck():
		_listen()
		return
	hand.hold()
	church.burst()
	if stage.cast.knows_anyone():
		stage.cast.keep_off()
		_listen()


func _listen() -> void:
	_time = 0.0
	_has_struck = false
