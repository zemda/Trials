shader_type canvas_item;

uniform vec4 edge_color_a : source_color = vec4(0.1, 0.9, 0.5, 1.0);
uniform vec4 edge_color_b : source_color = vec4(0.6, 0.35, 1.0, 1.0);
uniform vec4 fill_top : source_color = vec4(0.08, 0.04, 0.22, 1.0);
uniform vec4 fill_deep : source_color = vec4(0.01, 0.01, 0.06, 1.0);
uniform float fill_alpha_top : hint_range(0.0, 1.0) = 0.8;
uniform float fill_alpha_deep : hint_range(0.0, 1.0) = 0.94;
uniform float wave_height = 3.0;
uniform float edge_offset = 90.0;

varying vec2 local;
varying vec2 world;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float wave(float x) {
	return sin(x * 0.045 + TIME * 1.3) * wave_height + sin(x * 0.11 - TIME * 0.9) * wave_height * 0.5;
}

float sparks(float x, float d, float spacing, float seed) {
	float cell = floor(x / spacing);
	float h = hash(cell + seed);
	if (h < 0.5) {
		return 0.0;
	}
	float phase = fract(TIME * (0.18 + 0.2 * hash(cell * 3.1 + seed)) + hash(cell + seed * 7.0));
	float sx = (cell + 0.2 + 0.6 * hash(cell + seed * 2.0)) * spacing + sin(phase * 6.0 + h * 9.0) * 4.0;
	float sy = -phase * 70.0 - 3.0;
	float dist = length(vec2(x - sx, d - sy));
	return smoothstep(1.7, 0.4, dist) * (1.0 - phase);
}

void vertex() {
	local = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float d = local.y - edge_offset - wave(world.x);
	float depth = max(d, 0.0);
	float mixv = 0.5 + 0.5 * sin(world.x * 0.006 + TIME * 0.4);
	vec3 edge = mix(edge_color_a.rgb, edge_color_b.rgb, mixv);

	float line = smoothstep(2.2, 0.3, abs(d));
	float glow = exp(-abs(d) / 12.0) * (d < 0.0 ? 0.55 : 0.4);
	float g_a = clamp(line + glow, 0.0, 1.0);
	vec3 g_rgb = mix(edge, vec3(1.0), line * 0.6);

	float f_a = d > 0.0 ? mix(fill_alpha_top, fill_alpha_deep, clamp(depth / 220.0, 0.0, 1.0)) : 0.0;
	vec3 f_rgb = mix(fill_top.rgb, fill_deep.rgb, clamp(depth / 160.0, 0.0, 1.0));
	f_rgb += edge * 0.12 * exp(-depth / 40.0);
	f_rgb += edge * 0.03 * (0.5 + 0.5 * sin(depth * 0.08 - TIME * 1.5 + world.x * 0.02));

	float s = clamp(sparks(world.x, d, 22.0, 1.0) + sparks(world.x, d, 37.0, 5.0), 0.0, 1.0);
	g_a = clamp(g_a + s, 0.0, 1.0);
	g_rgb = mix(g_rgb, mix(edge, vec3(1.0), 0.7), s);

	float a = f_a + g_a - f_a * g_a;
	vec3 rgb = a > 0.0 ? (f_rgb * f_a * (1.0 - g_a) + g_rgb * g_a) / a : vec3(0.0);
	COLOR = vec4(rgb, a);
}
