shader_type canvas_item;
// what stands under the boards
#include "res://assets/shaders/stage/boards.gdshaderinc"

// of its DepthPlane
instance uniform float plane = 1.0;

void vertex() {
	tint = COLOR;
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	eye = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	if (paint.a < 0.5 || any(lessThan(place, corner))) {
		discard;
	}
	vec2 at = floor(on_plane(place, plane)) + 0.5;
	vec3 normal = facing_viewer(texture(NORMAL_TEXTURE, UV).rg);
	float lit = floor(under_lamps(at, at, normal, 0.75) * light_steps + lamp_dither(floor(UV / TEXTURE_PIXEL_SIZE))) / light_steps;
	COLOR = vec4(paint.rgb * tint.rgb * (night * (0.5 + 0.5 * normal.z) * exp(-at.y / sinks) + lamp_color * lit), 1.0);
}
