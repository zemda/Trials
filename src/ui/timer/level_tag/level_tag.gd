extends Control

const INTRO_FADE_IN := 0.3
const INTRO_HOLD := 2.5
const INTRO_SHRINK := 0.5

var _tween: Tween

@onready var _panel: Control = $Panel
@onready var _title: Label = $Panel/Row/Title
@onready var _deaths: Node = $Panel/Row/Deaths
@onready var _intro: Label = $Intro


func _ready() -> void:
	GameManager.level_started.connect(_on_level_started)
	if GameManager.session != null and GameManager.current_level != "":
		_show_tag()


func _on_level_started() -> void:
	_show_tag()
	if _panel.visible:
		_play_intro()


func _show_tag() -> void:
	var level := LevelCatalog.find(GameManager.current_level)
	_title.text = level.title if level != null else ""
	_panel.visible = level != null
	_deaths.bind(GameManager.session.record)


func _play_intro() -> void:
	if _tween != null:
		_tween.kill()
	_intro.text = _title.text
	_intro.scale = Vector2.ONE
	_intro.position = Vector2(4, 70)
	_intro.modulate.a = 0.0
	_panel.modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_property(_intro, "modulate:a", 1.0, INTRO_FADE_IN)
	_tween.tween_interval(INTRO_HOLD)
	_tween.tween_property(_intro, "scale", Vector2.ONE * 0.5, INTRO_SHRINK).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	var target := _title.global_position - global_position
	_tween.parallel().tween_property(_intro, "position", target, INTRO_SHRINK).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_finish_intro)


func _finish_intro() -> void:
	_intro.modulate.a = 0.0
	_panel.modulate.a = 1.0
