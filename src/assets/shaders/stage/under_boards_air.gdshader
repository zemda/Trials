shader_type canvas_item;
render_mode blend_add;
// dust in the light that falls through the boards
#include "res://assets/shaders/stage/boards.gdshaderinc"

// the planes between which it hangs
uniform float near_plane = 1.0;
uniform float far_plane = 0.87;
uniform vec2 drift = vec2(2.6, 1.1);
uniform sampler2D dust : filter_linear, repeat_enable;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	eye = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 at = floor(place) + 0.5;
	float thick = 0.15 + 1.3 * smoothstep(0.3, 0.7, texture(dust, (at + drift * TIME) * vec2(0.0045, 0.003)).r) * (0.5 + texture(dust, (at - drift.yx * TIME) * 0.011).r);
	float lit = under_lamps(on_plane(at, near_plane), on_plane(at, far_plane), vec3(0.0), 0.0) * thick;
	lit = floor(lit * 60.0 + lamp_dither(at)) / 60.0;
	COLOR = vec4(lamp_color * lit, 1.0);
}
