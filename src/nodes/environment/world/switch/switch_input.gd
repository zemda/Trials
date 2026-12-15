class_name SwitchInput
extends RefCounted

var channel: String = ""
var all: bool = false
var invert: bool = false

var _host: Node
var _sources: Array = []
var _seen: int = -1


func _init(host: Node) -> void:
	_host = host


func sources() -> Array:
	if _seen != SwitchLink.version:
		_sources = SwitchLink.find_sources(_host, channel)
		_seen = SwitchLink.version
	return _sources


func wanted() -> bool:
	return SwitchLink.evaluate(sources(), all, invert, false)


func snapshot() -> bool:
	return SwitchLink.evaluate(sources(), all, invert, true)
