extends HBoxContainer

const POP_SCALE := 1.6
const POP_TIME := 0.25

var _record: RunRecord
var _tween: Tween

@onready var _count: Label = $Count


func bind(record: RunRecord) -> void:
	if _record != null:
		_record.death_added.disconnect(_on_death_added)
	_record = record
	_record.death_added.connect(_on_death_added)
	_count.text = str(_record.total_deaths())


func _on_death_added() -> void:
	_count.text = str(_record.total_deaths())
	if _tween != null:
		_tween.kill()
	pivot_offset = size / 2.0
	scale = Vector2.ONE * POP_SCALE
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE, POP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
