class_name WeaverShuttleCue
extends Node
## sends the shuttle so that it flies on the clacks of her bar

@export var fight: WeaverFight
@export var shuttle: Shuttle
## after he was wound back it stays in its box for one bar
@export var reel: ThreadReel
## seconds the first one of a round shows itself before the usual warning
@export var first_shows := 0.75

var _first := true
var _from_far := false
var _was_pulled := false
## the clack it does not fly on
var _rests_on := -1


func _ready() -> void:
	fight.stage_began.connect(_on_stage_began)


func _physics_process(_delta: float) -> void:
	if reel.is_pulling() and not _was_pulled:
		_rest_once()
	_was_pulled = reel.is_pulling()
	if shuttle.is_coming():
		return
	var lead := shuttle.warn + (first_shows if _first else 0.0)
	# the long lead can reach past the next clack
	for clack: int in [fight.beat.count + 1, fight.beat.count + 2]:
		if clack != _rests_on and fight.shuttle_flies_on(clack) and fight.beat.until(clack) <= lead:
			_send()
			return


func _rest_once() -> void:
	if not fight.beat.runs or fight.weaver.bar_from < 0:
		return
	if shuttle.is_coming() and not shuttle.is_flying():
		shuttle.call_off()
	for ahead in fight.weaver.stage.bar:
		if fight.shuttle_flies_on(fight.beat.count + 1 + ahead):
			_rests_on = fight.beat.count + 1 + ahead
			return


func _send() -> void:
	# the first comes out of the box on his side, where he can see it
	if _first:
		var middle := shuttle.global_position.x + shuttle.reach * Shuttle.TILE / 2.0
		_from_far = (GameManager.get_player().global_position.x > middle) == (shuttle.reach > 0.0)
	shuttle.send(_from_far, first_shows if _first else 0.0)
	_first = false
	_from_far = not _from_far


func _on_stage_began(stage: WeaverStage) -> void:
	_first = true
	_rests_on = -1
	if stage.shuttle_on.is_empty():
		shuttle.call_off()
