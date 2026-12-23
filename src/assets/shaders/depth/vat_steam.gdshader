shader_type canvas_item;

#include "res://assets/shaders/depth/over_vat.gdshaderinc"

varying vec2 texel;

void vertex() {
	texel = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 q = floor(texel) + 0.5;
	float most = 0.0;
	for (int i = 0; i < 16 && vats[i].w > 0.0; i++) {
		float up = vats[i].z - q.y;
		float aside = max(max(vats[i].x - q.x, q.x - vats[i].y), 0.0);
		most = max(most, vats[i].w * exp(-length(vec2(aside, up > 0.0 ? up : -up * 2.0)) / reach));
	}
	float drift = cloud(q * vec2(0.011, 0.019) + vec2(TIME * 0.05, TIME * 0.09)) + 0.5 * cloud(q * vec2(0.027, 0.041) + vec2(-TIME * 0.07, TIME * 0.16));
	float lit = stepped(sqrt(max(most * (1.0 + 0.5 * drift), 0.0) / MOST), LEVELS, dither(q));
	COLOR = vec4(night * 0.2 + glow * lit * lit * MOST * 0.12, 1.0);
}
