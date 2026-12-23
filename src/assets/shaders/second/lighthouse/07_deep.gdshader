shader_type canvas_item;
// the sea the tower lies on, cut open under its floor. It only stands: dark, with a lit skin where a window lets the light in

uniform float clock = 0.0;
uniform vec4 tones[5] : source_color;

varying vec2 at;

void vertex() {
	// from the corner of the beat
	at = VERTEX + vec2(-384.0, 88.0);
}

float bayer(vec2 p) {
	ivec2 c = ivec2(mod(p, 4.0));
	const float order[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};
	return (order[c.y * 4 + c.x] + 0.5) / 16.0;
}

#include "res://assets/shaders/parts/noise.gdshaderinc"

void fragment() {
	vec2 p = floor(at) + 0.5;
	float deep = p.y - 98.0 - floor(2.2 * sin(p.x * 0.07 + clock * 2.1) + 1.6 * sin(p.x * 0.19 - clock * 3.4) + 0.5);
	if (deep < 0.0) {
		discard;
	}
	// light that falls in from above and is gone soon
	float shaft = noise(vec2((p.x + deep * 0.35) * 0.035, clock * 0.5));
	float tone = 0.62 * exp(-deep / 34.0) + 0.42 * shaft * exp(-deep / 80.0) + 0.10 * noise(vec2(p.x * 0.02 + clock * 0.3, p.y * 0.07));
	int step_ = clamp(int(floor(tone * 5.0 + bayer(p) - 0.5)), 0, 4);
	COLOR = deep < 2.0 ? vec4(0.88, 1.0, 0.95, 1.0) : tones[step_];
}
