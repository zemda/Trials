class_name FramePacer
extends RefCounted

const SLICE_USEC := 8000

var _node: Node
var _slice := SLICE_USEC
var _slice_end := 0


func _init(node: Node, slice_usec := SLICE_USEC) -> void:
	_node = node
	_slice = slice_usec


func begin() -> void:
	_slice_end = Time.get_ticks_usec() + _slice


## waits a frame once the current slice of work has run long enough, false when the node is gone by then
func pace() -> bool:
	if not is_instance_valid(_node):
		return false
	if Time.get_ticks_usec() < _slice_end:
		return true
	if _slice_end != 0:
		await _node.get_tree().process_frame
	begin()
	return is_instance_valid(_node)
