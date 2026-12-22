shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "res://assets/shaders/depth/beat_light.gdshaderinc"

uniform sampler2D thin : filter_nearest, repeat_disable, hint_default_black;
// the colours that the red of both drawings names, the first is a hole
uniform vec4 tones[64] : source_color;
uniform vec4 thin_tones[64];
uniform bool named = false;
// rows the lake reaches on the floor and under the ceiling
uniform vec2 lake = vec2(1e6, -1e6);
// 1 while it lies on the floor, -1 under the ceiling
uniform float down = 1.0;
// px between the lake and where it lies
uniform float ebb = 0.0;
uniform float swell = 1.0;
uniform vec3 acid : source_color = vec3(0.062, 0.037, 0.03);

float ripple(float row, float x) {
	float quick = sin(row * 1.31 + TIME * 1.9 + 1.7 * sin(x * 0.021 + TIME * 0.5));
	return (0.7 * quick + sin(row * 0.47 - TIME * 1.1 + x * 0.013)) * (0.6 + row * 0.045) * swell;
}

void fragment() {
	vec2 at = UV / TEXTURE_PIXEL_SIZE;
	float row = down > 0.0 ? at.y - lake.x - ebb : lake.y - ebb - at.y;
	if (row > 0.0) {
		at += vec2(ripple(floor(row), at.x), -2.0 * row * down);
	}
	ivec2 texel = ivec2(floor(at));
	if (any(lessThan(texel, ivec2(0))) || any(greaterThanEqual(texel, textureSize(TEXTURE, 0)))) {
		discard;
	}
	vec4 own = texelFetch(TEXTURE, texel, 0);
	float through = texelFetch(thin, min(texel, textureSize(thin, 0) - 1), 0).r;
	if (named) {
		own = tones[int(own.r * 255.0 + 0.5)];
		through = thin_tones[int(through * 255.0 + 0.5)].r;
	}
	if (own.a < 0.5) {
		discard;
	}
	vec3 lit = lit_from_behind(own.rgb, through, at);
	if (row > 0.0) {
		float under = clamp(row / 150.0, 0.0, 1.0);
		lit = lit * (0.76 - 0.3 * under) + acid * (0.6 + 0.4 * under);
	}
	COLOR = vec4(lit, 1.0);
}
