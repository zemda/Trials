class_name PromptBook
extends Node
## Notes for each scene between two flags how often he fell in it. One for every act of the level.

var _tries: TryBook
var _record: RunRecord


func _ready() -> void:
	# the level enters its session and the flags come after it
	_begin.call_deferred()


func _exit_tree() -> void:
	if _record != null:
		_record.death_added.disconnect(_tries.fall)


func _begin() -> void:
	_tries = GameManager.session.tries
	_record = GameManager.session.record
	_record.death_added.connect(_tries.fall)
	_tries.enter(owner.scene_file_path, GameManager.get_level_time())
	for flag: Checkpoint in get_tree().get_nodes_in_group(Checkpoint.GROUP):
		flag.checkpoint_activated.connect(_on_flag)


func _on_flag(_flag: Checkpoint) -> void:
	_tries.open(owner.scene_file_path, GameManager.get_level_time())
