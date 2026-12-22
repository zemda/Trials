class_name LoomShuttles
extends Node2D
## Wooden boats that carry the weft through the warp.

@export var texture: Texture2D
@export var yarn := Color(0.62, 0.5, 0.66, 0.9)
## px they stand ready outside of the cloth
@export var berth := 12.0

var _seen := Vector2.INF
var _started := 0
var _cloth: LoomCloth

@onready var _clack: AudioStreamPlayer2D = $Clack


func _ready() -> void:
	_cloth = get_parent()


func _process(_delta: float) -> void:
	var now := Vector2(_cloth.done, _cloth.fronts[mini(_cloth.done, _cloth.fronts.size() - 1)])
	if now != _seen:
		_seen = now
		queue_redraw()
		_clatter(now.y)


## one after the other sets off
func _clatter(front: float) -> void:
	var started := ceili(front / (_cloth.lag * LoomCloth.SHUTTLE))
	if started > _started and started * LoomCloth.SHUTTLE <= _cloth.strip:
		_clack.position = _cloth.corner() + Vector2(front * _cloth.cell if _cloth.ways[_cloth.done] > 0 else _cloth.extent().x - front * _cloth.cell, _cloth.extent().y - 60.0)
		_clack.pitch_scale = randf_range(1.25, 1.5)
		_clack.play()
	_started = started


func _draw() -> void:
	var k := _cloth.done
	if k == _cloth.ways.size():
		return
	var wide := _cloth.extent().x
	var ahead := texture.get_width() * 0.5
	for group in ceili(_cloth.strip / float(LoomCloth.SHUTTLE)):
		var row := group * LoomCloth.SHUTTLE
		var x := clampf(_cloth.laid(k, row) * _cloth.cell, -berth, wide + berth)
		if x > wide:
			continue
		if _cloth.ways[k] < 0:
			x = wide - x
		var at := _cloth.corner() + Vector2(x + ahead * _cloth.ways[k], _cloth.extent().y - (_cloth.hem + k * _cloth.strip + row + 3.5) * _cloth.cell)
		draw_line(at - Vector2((ahead + 7.0) * _cloth.ways[k], 0.0), at, yarn, 1.0)
		draw_texture(texture, (at - texture.get_size() * 0.5).round())
