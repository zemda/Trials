extends Control

var covered := false:
	set(value):
		covered = value
		visible = not covered
## something behind it has to be seen
var dimmed := false

@onready var run_time_label = $Right/Panel/VBoxContainer/RunTimeLabel
@onready var best_run_time_label = $Right/Panel/VBoxContainer/BestRunTimeLabel
@onready var unranked_label: Label = $Right/UnrankedLabel


func _ready() -> void:
	GameManager.level_loaded.connect(_update_all_labels)
	GameManager.level_started.connect(_update_all_labels)
	GameManager.run_completed.connect(_on_run_completed)

	_update_all_labels()


func _process(delta: float) -> void:
	modulate.a = move_toward(modulate.a, HudDim.LEFT if dimmed else 1.0, HudDim.FADE * delta)
	if GameManager.current_level != "":
		_update_run_time_label()
		_update_unranked_label()


func _update_all_labels() -> void:
	_update_run_time_label()
	_update_best_run_time_label()
	_update_unranked_label()


func _update_run_time_label() -> void:
	run_time_label.text = TimeFormat.clock(GameManager.get_current_run_time())


func _update_best_run_time_label() -> void:
	var session := GameManager.session
	if session != null and not session.has_run_time():
		best_run_time_label.text = "best " + TimeFormat.best(GameManager.get_best_time_for_level(GameManager.current_level))
	else:
		best_run_time_label.text = "best " + TimeFormat.best(GameManager.get_best_run_time())


# the session of a level started on its own appears after this node is ready
func _update_unranked_label() -> void:
	var session := GameManager.session
	unranked_label.visible = session != null and not session.is_ranked()
	if unranked_label.visible:
		unranked_label.text = "unranked: " + session.unranked_reason()


func _on_run_completed(_run_time: float) -> void:
	_update_best_run_time_label()
