shader_type canvas_item;
// the flood between the houses, in section. It lies `depth` px below the upper edge of its rectangle and runs the way the wave drives it

#include "res://assets/shaders/second/roofs/flood_surface.gdshaderinc"

uniform float clock = 0.0;
// from the depth to the foam
uniform vec4 tones[8] : source_color;
uniform vec4 crest : source_color = vec4(0.62, 0.78, 0.7, 1.0);
uniform float depth = 14.0;
uniform float runs = 70.0;
uniform float brightness = 1.0;

varying vec2 world;
varying float top;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	top = MODEL_MATRIX[3].y;
}

void fragment() {
	vec2 at = floor(world) + 0.5;
	float run = at.x - clock * runs;
	float under = floor(at.y - top - depth - swell(run, clock));
	if (under < 0.0) {
		discard;
	}
	float near = exp(-under / 34.0);
	float body = noise(vec2(run * 0.013, under * 0.075 - clock * 0.2)) * 0.6 + noise(vec2(run * 0.041 - clock * 0.4, under * 0.19)) * 0.4;
	float light = 0.05 + 0.22 * body + near * (0.08 + 0.55 * body);
	if (under < 110.0) {
		float thread = abs(noise(vec2(run * 0.021 - clock * 0.3, under * 0.11 + 40.0)) - 0.5);
		light += (0.05 - 0.05 * under / 110.0 + 0.30 * near) * smoothstep(0.045, 0.0, thread);
	}
	float foam = 0.0;
	if (under < 9.0) {
		foam = noise(vec2(run * 0.09, clock * 1.3)) * 0.6 + noise(vec2(run * 0.31, clock * 2.4 + 9.0)) * 0.4;
		light += 0.7 * step(under, 9.0 * foam * foam) * (0.35 + 0.65 * foam);
	}
	int tone = int(clamp(floor(light * brightness * 8.0 + bayer(at) - 0.5), 0.0, 7.0));
	COLOR = under < 2.0 && foam > 0.36 ? crest : vec4(tones[tone].rgb, mix(0.86, 1.0, smoothstep(0.0, 80.0, under)));
}
