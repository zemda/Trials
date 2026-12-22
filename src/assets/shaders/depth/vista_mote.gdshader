shader_type canvas_item;

#include "res://assets/shaders/depth/vista_plane.gdshaderinc"

// dust is only seen where light falls on it
varying vec2 texel;

void vertex() {
	texel = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float depth = depth_of(near_scale);
	if (COLOR.a * light_at(texel / near_scale, depth) < 0.35) {
		discard;
	}
	COLOR = vec4(through_air(COLOR.rgb * light_tint * daylight, depth, 1.0, 0.0), 1.0);
}
