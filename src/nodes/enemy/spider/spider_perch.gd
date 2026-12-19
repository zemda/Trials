class_name SpiderPerch
extends RefCounted
## A stretch of outline the spider walks, and the bounds of its patrol there.

var surface: SpiderSurface
var start_s := 0.0
var s_min := 0.0
var s_max := 0.0
var circling := false


## Bounds `reach` px of outline to either side of `at_s`, or just `at_s` for a reach of 0.
func _init(outline: SpiderSurface, at_s: float, reach: float) -> void:
	surface = outline
	start_s = at_s
	s_min = at_s
	s_max = at_s
	if reach <= 0.0:
		return
	if outline.closed and outline.length <= reach * 2.0:
		circling = true
		return
	var start_u := outline.body_u_at(at_s)
	var low := start_u - reach
	var high := start_u + reach
	if outline.closed:
		s_max = at_s + fposmod(outline.s_at_u(outline.wrap_u(high)) - at_s, outline.body_length)
		s_min = at_s - fposmod(at_s - outline.s_at_u(outline.wrap_u(low)), outline.body_length)
	else:
		s_max = maxf(at_s, outline.s_at_u(minf(high, outline.length - Spider.LEG_MARGIN)))
		s_min = minf(at_s, outline.s_at_u(maxf(low, Spider.LEG_MARGIN)))
