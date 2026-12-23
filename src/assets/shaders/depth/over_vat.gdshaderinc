#include "res://assets/shaders/depth/place_light.gdshaderinc"

// what hangs and stands around the vats, all its light comes up out of them
// x from, x to and y of the dye in texels of the sheet, how strong
uniform vec4 vats[16];
uniform vec3 glow : source_color = vec3(0.86, 0.60, 1.0);
// left where no light comes
uniform vec3 night : source_color = vec3(0.05, 0.045, 0.075);
// texels above the dye where a third of the light is left
uniform float reach = 105.0;
// steam in front of it, more on the planes farther off
uniform float steam : hint_range(0.0, 1.0) = 0.0;
uniform float haze = 0.15;

const float LEVELS = 24.0;
const float MOST = 2.5;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float cloud(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(0.0, 1.0, p - cell);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y) * 2.0 - 1.0;
}

// wet things gleam
float from_vats(vec2 q, float wet) {
	float sum = 0.0;
	for (int i = 0; i < 16 && vats[i].w > 0.0; i++) {
		vec4 vat = vats[i];
		float up = vat.z - q.y;
		float far = length(vec2(max(max(vat.x - q.x, q.x - vat.y), 0.0), max(up, 0.0)));
		if (far > reach * 5.0) {
			continue;
		}
		// the dye is never still, its light runs up in streaks, finer close to it
		vec2 streak = vec2((q.x - 0.5 * (vat.x + vat.y)) / (far + 90.0) * 7.0, log(far + 40.0) * 3.0);
		float play = cloud(streak + vec2(TIME * 0.21, TIME * 0.34)) + 0.6 * cloud(streak * 2.3 + vec2(-TIME * 0.31, TIME * 0.62));
		sum += vat.w * exp(-far / reach) * mix(0.2, 1.0, smoothstep(-60.0, 10.0, up)) * (1.0 + mix(0.35, 0.8, wet) * play);
	}
	return max(sum, 0.0);
}

vec3 over_vat(vec4 paint, vec2 q, float tone) {
	float lit = stepped(sqrt(from_vats(q, step(paint.a, 0.9)) / MOST), LEVELS, dither(q));
	lit *= lit * MOST;
	return mix(paint.rgb * (night + glow * lit * tone), glow * lit * haze, steam);
}
