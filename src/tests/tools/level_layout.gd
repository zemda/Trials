class_name LevelLayout
extends RefCounted
## What a level scene places and where its solid tiles are, read from the scene file without running it.

const EXIT_SCENE := "res://levels/level_done_area/LevelDoneArea.tscn"
const TELEPORT_SCENE := "res://levels/teleport_area/TeleportArea.tscn"
const HAZARD_BOX := Rect2(0.0, -16.0, 16.0, 16.0)

var path := ""
var bounds := Rect2()
var kill_y := 0.0
var spawn := Vector2.ZERO
var checkpoints: Array[Dictionary] = []
var exits: Array[Vector2] = []
var exit_art: Array[Rect2] = []
var hook_points: Array[Dictionary] = []
var teleports: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var placed: Array[Dictionary] = []
var hazards: Array[Rect2] = []

var _layers: Array[Dictionary] = []
var _ledges: Array[Rect2] = []


static func read(scene_path: String) -> LevelLayout:
	var layout := LevelLayout.new()
	var level: LevelManager = (load(scene_path) as PackedScene).instantiate()
	layout.path = scene_path
	layout.bounds = Rect2(level.camera_limit_left, level.camera_limit_top,
			level.camera_limit_right - level.camera_limit_left, level.camera_limit_bottom - level.camera_limit_top)
	layout.kill_y = level.respawn_height
	layout.spawn = level.player_start_point.position
	for child in level.get_children():
		layout._collect(child, Transform2D.IDENTITY)
	level.free()
	return layout


## a flag may stand on a still body as well as on a tile
func is_floor(point: Vector2) -> bool:
	return is_solid(point) or _ledges.any(func(ledge: Rect2) -> bool: return ledge.has_point(point))


func level_name() -> String:
	return path.get_file().get_basename()


func is_solid(point: Vector2) -> bool:
	return overlaps_solid(Rect2(point, Vector2.ZERO))


func overlaps_solid(box: Rect2) -> bool:
	for layer in _layers:
		var local: Rect2 = layer.to_local * box
		var tile: Vector2 = layer.tile
		var first := Vector2i((local.position / tile).floor())
		var last := Vector2i(((local.end - Vector2(0.01, 0.01)).max(local.position) / tile).floor())
		for x in range(first.x, last.x + 1):
			for y in range(first.y, last.y + 1):
				if layer.cells.has(Vector2i(x, y)):
					return true
	return false


## How far the box falls straight down before it rests on a tile, INF when it would pass the kill line first.
func drop(box: Rect2) -> float:
	var fallen := 0.0
	while box.end.y + fallen < kill_y:
		if overlaps_solid(Rect2(box.position + Vector2(0.0, fallen + 1.0), box.size)):
			return fallen
		fallen += 1.0
	return INF


func touches_hazard(box: Rect2) -> bool:
	for hazard in hazards:
		if hazard.intersects(box):
			return true
	return false


func _collect(node: Node, parent: Transform2D) -> void:
	var xform := parent
	if node is Node2D:
		xform = parent * (node as Node2D).transform
	if node is TileMapLayer:
		_add_layer(node as TileMapLayer, xform)
		return
	if node is StaticBody2D:
		_add_ledges(node as StaticBody2D, xform)
	if node.scene_file_path != "" and node is Node2D:
		if _add_placed(node as Node2D, xform) and not node.get_node_or_null("Tiles") is TileMapLayer:
			return
	for child in node.get_children():
		_collect(child, xform)


func _add_layer(layer: TileMapLayer, xform: Transform2D) -> void:
	if not layer.collision_enabled or layer.tile_set == null:
		return
	var cells := {}
	for cell in layer.get_used_cells():
		var data := layer.get_cell_tile_data(cell)
		if data != null and data.get_collision_polygons_count(0) > 0:
			cells[cell] = true
	_layers.append({"to_local": xform.affine_inverse(), "tile": Vector2(layer.tile_set.tile_size), "cells": cells})


func _add_ledges(body: StaticBody2D, xform: Transform2D) -> void:
	for child in body.get_children():
		var shape := child as CollisionShape2D
		if shape == null:
			continue
		# outside the tree nothing has sized it yet
		if shape is FittedShape:
			(shape as FittedShape).fit(Vector2(body.get("size")) * 16.0)
		if shape.shape is RectangleShape2D:
			_ledges.append((xform * shape.transform) * shape.shape.get_rect())


## True when the node's children belong to it and need no visit of their own.
func _add_placed(node: Node2D, xform: Transform2D) -> bool:
	var at := xform.origin
	placed.append({"name": node.name, "at": at})
	var key := node.scene_file_path.get_file().get_basename().to_lower()
	if key.begins_with("spike") or key.begins_with("hazard"):
		hazards.append(xform * HAZARD_BOX)
	elif node is Checkpoint:
		checkpoints.append({"name": node.name, "origin": at, "base": at + (node as Checkpoint).pole_base_offset()})
	elif node.scene_file_path == EXIT_SCENE:
		exits.append(at)
		if (node as LevelDoneArea).framed:
			exit_art.append(xform * (node as LevelDoneArea).art_rect())
	elif node.scene_file_path == TELEPORT_SCENE:
		teleports.append({"name": node.name, "at": at,
				"happy": xform * (node.get_node("HappyPath") as Node2D).position,
				"sad": xform * (node.get_node("SadPath") as Node2D).position})
	elif node is HookPoint:
		var strip := node.get_node("CollisionShape2D") as CollisionShape2D
		hook_points.append({"name": node.name, "face": xform * (strip.position + Vector2(0.0, strip.shape.get_rect().size.y))})
	elif node is Shade:
		pass
	elif node.get_parent() != null and node.get_parent().name == "Enemies":
		enemies.append({"name": node.name, "body": _body(node, xform)})
	return true


## The enemy's own collision box, or a point at its origin when it has none.
func _body(node: Node2D, xform: Transform2D) -> Rect2:
	for child in node.get_children():
		var shape := child as CollisionShape2D
		if shape != null and shape.shape != null:
			return (xform * shape.transform) * shape.shape.get_rect()
	return Rect2(xform.origin, Vector2.ZERO)
