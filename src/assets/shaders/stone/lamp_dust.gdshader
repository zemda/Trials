shader_type canvas_item;
render_mode skip_vertex_transform, unshaded, blend_add;

// one grain in each field and three layers of them, all of their motion is made here

#include "res://assets/shaders/depth/depth_view.gdshaderinc"
#include "res://assets/shaders/stone/lamps.gdshaderinc"

uniform vec3 dust : source_color = vec3(0.66, 0.62, 0.50);
uniform float most : hint_range(0.0, 1.0) = 0.5;

// fields of a layer, as many as the view has where they are smallest
const ivec2 MANY = ivec2(28, 17);
// px of the field in which there is one, and px a second it sinks
const float FIELD = 32.0;
const vec2 SINKS = vec2(4.0, 3.0);

varying flat float seen;

vec2 some(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.xx + p.yz) * p.zy);
}

void vertex() {
	vec2 middle = (view_to_world(SCREEN_MATRIX, CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	int spot = INSTANCE_ID % (MANY.x * MANY.y);
	float near = float(INSTANCE_ID / (MANY.x * MANY.y));
	float field = FIELD * (1.0 + 0.45 * near);
	vec2 sunk = vec2(SINKS.x * (near - 1.0), SINKS.y * (1.0 + 0.5 * near)) * TIME;
	vec2 cell = floor((middle - sunk) / field) + vec2(ivec2(spot % MANY.x, spot / MANY.x) - MANY / 2);
	vec2 one = some(cell + near * 71.0);
	vec2 at = (cell + 0.2 + 0.6 * one) * field + 5.0 * sin(TIME * (0.2 + 0.3 * one.yx) + one * 6.28) + sunk;
	bool big = one.x > 0.8;
	at = big ? round(at) : floor(at) + 0.5;
	float lit = 0.0;
	for (int i = 0; i < lamps.length(); i++) {
		if (lamps[i].w == 0.0) {
			break;
		}
		lit += lamp_on(at, lamps[i]);
	}
	seen = (0.2 + 0.8 * one.y) * most * min(lit, 1.0);
	VERTEX = at + (seen > 0.004 ? VERTEX * (big ? 2.0 : 1.0) : vec2(0.0));
}

void fragment() {
	COLOR = vec4(dust * seen, 1.0);
}
