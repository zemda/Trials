shader_type canvas_item;
render_mode unshaded, blend_add;

// The air in the band of a lamp: rays that begin at his eyes. Where it ends shows on what it touches (lamps.gdshaderinc), never as a line.

#include "res://assets/shaders/stone/lamps.gdshaderinc"

uniform vec3 tint : source_color = vec3(1.0, 0.92, 0.74);
uniform float power : hint_range(0.0, 1.0) = 0.15;
uniform float dust : hint_range(0.0, 1.0) = 0.22;

// how much of it the floor and what stands on it get
const float LOW = 0.55;

varying vec2 at;
varying float height;

void vertex() {
	at = VERTEX;
	height = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y;
}

float dice(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float streak(float y) {
	float i = floor(y);
	float f = fract(y);
	return mix(dice(i), dice(i + 1.0), f * f * (3.0 - 2.0 * f));
}

void fragment() {
	vec2 p = floor(at) + 0.5;
	float near = exp(-p.x / 150.0);
	float y = p.y / (1.0 + p.x / 170.0);
	float rays = 0.62 * streak(y * 0.16 + sin(TIME * 0.11) * 1.5) + 0.38 * streak(y * 0.47 - TIME * 0.09 + 9.0);
	float core = exp(-abs(p.y) / (7.0 + p.x * 0.22)) * exp(-p.x / 60.0);
	// thinner towards its edge
	float body = 1.0 - 0.6 * smoothstep(0.0, 1.0, abs(p.y) / band_high(p.x));
	float light = power * (mix(0.22, 1.0, near) * (0.45 + 0.9 * rays) * body + 0.9 * core);
	vec2 grain = floor(p + vec2(TIME * 2.6, TIME * 1.1 + 5.0 * sin(TIME * 0.3 + p.x * 0.02)));
	light += dust * near * step(0.9965, dice(grain.x + grain.y * 57.0)) * (0.5 + 0.5 * sin(TIME * 1.7 + grain.x));
	COLOR = vec4(tint, light * band_on(p) * mix(LOW, 1.0, smoothstep(0.0, 40.0, -height)));
}
