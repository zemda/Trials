class_name YarnWeaver
extends SmallWeaver
## Pulls its own yarn from one spot to another, leaves it tied a while and rolls it up, by the clock.

## the two ends of its yarn, px from its place
@export var from := Vector2(32, 0)
@export var to := Vector2(208, 0)
## seconds
@export var first_after := 0.5
@export var rest := 1.6
@export var pull_time := 1.2
@export var held := 2.6

@onready var yarn: ThreadLine = $Yarn


func _ready() -> void:
	super()
	_wait_first()


func reset() -> void:
	yarn.drop()
	super()
	_wait_first()


func _leave() -> void:
	super()
	yarn.roll_up()


func _wait_first() -> void:
	($"FSM/0_Rest" as YarnRest).wait = first_after
