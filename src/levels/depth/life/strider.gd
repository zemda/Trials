class_name Strider
extends Node2D
## Something huge that walks along the horizon. A foot stays where it stands until the body has gone past it.

signal stepped(at: Vector2)

const STANCE := 0.72

@export var body: Texture2D
@export var speed := 9.0
## x it comes from and goes to before it starts again
@export var path := Vector2(-560.0, 960.0)
@export var start := 0.0
@export var hip_height := 118.0
@export var upper := 104.0
@export var lower := 172.0
@export var stride := 92.0
@export var lift := 30.0
@export var hips: Array[float] = [-26.0, 24.0, -12.0, 34.0]
@export var color := Color(0.1, 0.04, 0.07, 0.75)
## what the legs fade to where they stand in the mist
@export var foot_color := Color(0.2, 0.07, 0.09, 0.75)

var _gone := 0.0


func _ready() -> void:
	_gone = start


func _process(delta: float) -> void:
	var before := (path.x + _gone) / stride
	_gone = fposmod(_gone + speed * delta, path.y - path.x)
	var step := (path.x + _gone) / stride
	for i in hips.size():
		var offset := i / float(hips.size())
		if floorf(step + offset) > floorf(before + offset):
			stepped.emit(to_global(Vector2(path.x + _gone + hips[i], 0.0)))
	queue_redraw()


func _draw() -> void:
	var x := path.x + _gone
	var step := x / stride
	var hang := Vector2(x, -hip_height + 3.0 * sin(step * TAU * 2.0))
	for i in hips.size():
		_draw_leg(hang + Vector2(hips[i], 0.0), step + i / float(hips.size()), i / float(hips.size()), signf(hips[i]))
	draw_texture(body, (hang - body.get_size() * Vector2(0.5, 0.42)).round())


func _draw_leg(hip: Vector2, phase: float, offset: float, side: float) -> void:
	var count := floorf(phase)
	var swing := smoothstep(0.0, 1.0, maxf(phase - count - STANCE, 0.0) / (1.0 - STANCE))
	var foot := Vector2((count - offset + STANCE * 0.5 + swing) * stride + side * stride * 0.5, -sin(swing * PI) * lift)
	var knee := TwoBone.joint(hip, foot, upper, lower, Vector2(side * 0.7, -1.0))
	draw_line(hip, knee, color, 5.0)
	draw_circle(knee, 4.0, color)
	var shin := knee.lerp(foot, 0.6)
	draw_line(knee, shin, color, 4.0)
	draw_line(shin, foot, foot_color, 3.0)
