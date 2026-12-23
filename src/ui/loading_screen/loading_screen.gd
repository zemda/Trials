extends CanvasLayer

@onready var _title: Label = $Control/CenterContainer/VBoxContainer/Title
@onready var _progress_bar: ProgressBar = $Control/CenterContainer/VBoxContainer/ProgressBar
@onready var _loading_text: Label = $Control/CenterContainer/VBoxContainer/LoadingText
@onready var _control_node := $Control
@onready var _progress_box := $Control/CenterContainer

var _current_progress: float = 0.0
var _target_progress: float = 0.0
var _progress_tween: Tween
var _fade_tween: Tween
var _dot_timer: Timer
var _dot_count: int = 0


func _ready() -> void:
	add_to_group("loading_screen")
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	
	_dot_timer = Timer.new()
	_dot_timer.wait_time = 0.4
	_dot_timer.timeout.connect(_animate_dots)
	add_child(_dot_timer)


func _process(delta: float) -> void:
	if visible and _current_progress < _target_progress:
		_current_progress = min(_current_progress + delta * 30.0, _target_progress)
		_progress_bar.value = _current_progress


func show_loading_screen(show_progress: bool = true, title: String = "") -> void:
	_stop_fade()
	if _progress_tween:
		_progress_tween.kill()
	visible = true
	layer = 128
	_progress_box.visible = show_progress
	_title.text = title
	_title.visible = not title.is_empty()
	
	_current_progress = 0.0
	_target_progress = 0.0
	_progress_bar.value = 0
	
	_loading_text.text = "Loading"
	_dot_count = 0
	_dot_timer.start()
	
	_control_node.modulate.a = 1.0


func hide_loading_screen() -> void:
	_dot_timer.stop()
	
	_stop_fade()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_control_node, "modulate:a", 0.0, 0.3)
	_fade_tween.tween_callback(hide)


func _stop_fade() -> void:
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()


func is_telling() -> bool:
	return visible and _progress_box.visible


## share of the bar asked for so far, 0 where none is shown
func told() -> float:
	return _target_progress / 100.0 if is_telling() else 0.0


func update_progress(value: float) -> void:
	var percent = value
	if value <= 1.0:
		percent = value * 100
	
	_target_progress = maxf(percent, _target_progress)
	
	if abs(_target_progress - _current_progress) > 5.0:
		if _progress_tween and _progress_tween.is_valid():
			_progress_tween.kill()
		
		_progress_tween = create_tween()
		_progress_tween.tween_property(self, "_current_progress", _target_progress, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		_progress_tween.tween_callback(func(): _progress_bar.value = _current_progress)


func _animate_dots() -> void:
	_dot_count = (_dot_count + 1) % 4
	_loading_text.text = "Loading" + ".".repeat(_dot_count) + " ".repeat(3 - _dot_count)
