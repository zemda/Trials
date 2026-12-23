shader_type canvas_item;
// a painted set folded up under the boards
#include "res://assets/shaders/stage/boards.gdshaderinc"

// ways of folding side by side, red and green are the place on the picture, red 0 is bare wood
uniform sampler2D fold_shape : filter_nearest;
uniform sampler2D fold_normal : filter_nearest;
uniform vec2 fold_size = vec2(80.0, 128.0);
uniform vec3 wood : source_color = vec3(0.42, 0.3, 0.19);
instance uniform float fold = 0.0;
// below this part of a picture stands its name
instance uniform float painted = 0.68;
// of its DepthPlane
uniform float plane = 1.0;

void vertex() {
	tint = COLOR;
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	eye = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy;
}

void fragment() {
	ivec2 texel = ivec2(floor(UV * fold_size)) + ivec2(int(fold * fold_size.x), 0);
	vec4 shape = texelFetch(fold_shape, texel, 0);
	if (shape.a < 0.5 || any(lessThan(place, corner))) {
		discard;
	}
	vec2 at = floor(on_plane(place, plane)) + 0.5;
	vec3 paint = wood;
	if (shape.r > 0.02) {
		vec2 spot = vec2((shape.r - 0.04) / 0.96, shape.g * painted);
		vec2 aside = 0.45 * TEXTURE_PIXEL_SIZE;
		paint = 0.25 * (texture(TEXTURE, spot + aside).rgb + texture(TEXTURE, spot - aside).rgb + texture(TEXTURE, spot + vec2(aside.x, -aside.y)).rgb + texture(TEXTURE, spot + vec2(-aside.x, aside.y)).rgb);
	}
	vec3 normal = facing_viewer(texelFetch(fold_normal, texel, 0).rg);
	float lit = floor(under_lamps(at, at, normal, 0.75) * light_steps + lamp_dither(vec2(texel))) / light_steps;
	COLOR = vec4(paint * tint.rgb * (night * (0.5 + 0.5 * normal.z) * exp(-at.y / sinks) + lamp_color * lit), 1.0);
}
