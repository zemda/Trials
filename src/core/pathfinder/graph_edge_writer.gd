class_name GraphEdgeWriter
extends RefCounted
## fills fresh edge arrays node by node and swaps them into the graph at the end

var _first := PackedInt32Array()
var _from := PackedInt32Array()
var _to := PackedInt32Array()
var _move := PackedByteArray()
var _cost := PackedFloat32Array()
var _velocity := PackedVector2Array()
var _ticks := PackedInt32Array()
var _landing_x := PackedFloat32Array()


func _init(node_count: int) -> void:
	_first.resize(node_count + 1)


func start_node(node: int) -> void:
	_first[node] = _to.size()


func add(from: int, to: int, move: NavStep.Type, cost: float, velocity: Vector2, ticks: int,
		landing_x: float) -> void:
	_from.append(from)
	_to.append(to)
	_move.append(move)
	_cost.append(cost)
	_velocity.append(velocity)
	_ticks.append(ticks)
	_landing_x.append(landing_x)


## keeps the graph's edges of nodes from_node to to_node - 1 as they are
func copy_from(graph: PlatformGraph, from_node: int, to_node: int) -> void:
	if from_node >= to_node:
		return
	var first := graph.edge_first
	var begin := first[from_node]
	var end := first[to_node]
	var shift := _to.size() - begin
	for node in range(from_node, to_node):
		_first[node] = first[node] + shift
	_from.append_array(graph.edge_from.slice(begin, end))
	_to.append_array(graph.edge_to.slice(begin, end))
	_move.append_array(graph.edge_move.slice(begin, end))
	_cost.append_array(graph.edge_cost.slice(begin, end))
	_velocity.append_array(graph.edge_velocity.slice(begin, end))
	_ticks.append_array(graph.edge_ticks.slice(begin, end))
	_landing_x.append_array(graph.edge_landing_x.slice(begin, end))


func publish(graph: PlatformGraph) -> void:
	_first[_first.size() - 1] = _to.size()
	graph.edge_first = _first
	graph.edge_from = _from
	graph.edge_to = _to
	graph.edge_move = _move
	graph.edge_cost = _cost
	graph.edge_velocity = _velocity
	graph.edge_ticks = _ticks
	graph.edge_landing_x = _landing_x
