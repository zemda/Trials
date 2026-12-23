shader_type canvas_item;
render_mode skip_vertex_transform, blend_add;

// The look of a mask: gold light in the dust of the halls. MaskLook draws its parts and the lines around them, here they only get their shine.
#include "res://assets/shaders/stone/gold_look.gdshaderinc"

// where it comes from, in the px of the look
instance uniform vec2 source = vec2(0.0, -56.0);
// more blue than this and it is a line
instance uniform float is_line = 0.35;
// px it is thick and px it fades in at its top, 0 for a hard one
instance uniform vec2 fades = vec2(0.0);
// how bright the lines around it are
uniform float line = 0.42;
// px after which its rays are twice as wide
uniform float spread = 170.0;

varying vec2 world;
varying vec4 tint;
varying flat mat2 back;
varying flat vec2 origin;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	back = inverse(mat2(MODEL_MATRIX[0].xy, MODEL_MATRIX[1].xy));
	origin = MODEL_MATRIX[3].xy;
	tint = COLOR;
	VERTEX = world;
}

void fragment() {
	vec2 cell = floor(world) + 0.5;
	vec2 at = back * (cell - origin) - source;
	float deep = max(at.x, 0.0);
	float near = exp(-deep / reach.x);
	float y = at.y / (1.0 + deep / spread);
	float core = exp(-abs(at.y) / (7.0 + deep * 0.22)) * exp(-deep / 85.0);
	float shine = mix(reach.y, 1.0, near) * (0.72 + 0.5 * ray(y)) + 0.85 * core;
	if (tint.b > is_line) {
		shine = line * mix(0.6, 1.0, near) * smoothstep(2.0, 30.0, at.x);
	} else {
		shine += 0.5 * mote(cell);
	}
	if (fades.y > 0.0) {
		shine *= smoothstep(0.0, fades.y, at.y + source.y + fades.x);
	}
	COLOR = vec4(gold(tint.rgb, near + core), tint.a * shine);
}
