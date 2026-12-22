class_name SwitchTrigger
extends RefCounted

var on: bool = false
@export_storage var snap: bool = false
var cables: SwitchCables

var _host: Node2D
var _glyph: Sprite2D
var _player: Player = null
var _look: int = -1
var _on_paint: Callable
var _on_changed: Callable


func _init(host: Node2D, on_paint: Callable, on_changed: Callable) -> void:
	_host = host
	_on_paint = on_paint
	_on_changed = on_changed
	cables = SwitchCables.new(host)


func bind(glyph: Sprite2D) -> void:
	_glyph = glyph
	_player = GameManager.get_player()
	_on_paint.call()


func has_player() -> bool:
	return _player != null


func set_on(value: bool) -> void:
	on = value
	_on_paint.call()
	cables.paint(on)
	_on_changed.call(on)


func take_snapshot(keep: bool) -> void:
	snap = on and keep


func refresh_look() -> void:
	if _look != SwitchLink.version:
		_on_paint.call()


func refresh_cables(enabled: bool) -> void:
	cables.refresh(on, enabled)


func paint_glyph() -> void:
	_look = SwitchLink.version
	_glyph.texture = SwitchLink.glyph(_host, _host.symbol, _host.channel)
	_glyph.modulate = SwitchLink.accent(_host, _host.symbol, _host.channel) if on else Color.WHITE
