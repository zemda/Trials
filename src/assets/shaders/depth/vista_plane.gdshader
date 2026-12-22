shader_type canvas_item;
render_mode blend_disabled;

#include "res://assets/shaders/depth/vista_plane.gdshaderinc"

uniform sampler2D structure : filter_nearest, hint_default_transparent;
uniform vec4 lay;
// the colours its red names, the first is a hole
uniform vec4 tones[64] : source_color;

bool stands(vec2 q) {
	return solid(structure, lay, q);
}

vec4 art(vec2 q) {
	vec4 paint = drawn(structure, lay, q);
	return lay.w > 1.5 ? tones[int(paint.r * 255.0 + 0.5)] : paint;
}

#include "res://assets/shaders/depth/vista_face.gdshaderinc"

void fragment() {
	COLOR = face_at(floor(texel) + 0.5);
	if (COLOR.a < 0.5) {
		discard;
	}
}
