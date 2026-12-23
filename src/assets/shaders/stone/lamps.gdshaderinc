#include "res://assets/shaders/stone/gaze_edge.gdshaderinc"

// his lamp and those of his old selves: where the eyes are, where they look from -1 to 1, how bright they burn, those that are out stand last
uniform vec4 lamps[4];

// px the band of a lamp reaches and is high to either side of the eyes, narrow in front of them until it is as high as it gets
const vec2 BAND = vec2(480.0, 40.0);
const float NARROW = 5.0;
const float WIDENS = 72.0;
// px to either side of its edge, and the part of its way after which it runs out
const float RIM = 9.0;
const float RUNS_OUT = 0.66;
// how much higher the light round it gets with each px, and how much of the light that is
const float OPENS = 0.6;
const float ROUND_IT = 0.72;
// px after which half of it is left
const float REACH = 430.0;
// the little that falls beside it, from px to px
const vec2 AROUND = vec2(16.0, 120.0);
// px round him where it is held back, so that he stays the brightest
const vec2 CALM = vec2(20.0, 170.0);
// how much is left of it at the floor, behind guards and spears, and px over the floor from which it is whole
const vec2 FLOOR = vec2(0.3, 120.0);

float band_high(float ahead) {
	return mix(NARROW, BAND.y, smoothstep(-0.1, 1.0, ahead / WIDENS));
}

// what is seen of it, away from the eyes with x the way they look
float band_on(vec2 away) {
	float high = band_high(away.x);
	float soft = min(RIM, high);
	return step(0.0, away.x) * (1.0 - smoothstep(high - soft, high + soft, abs(away.y))) * (1.0 - smoothstep(RUNS_OUT, 1.0, away.x / BAND.x));
}

float lamp_on(vec2 p, vec4 lamp) {
	vec2 away = p - lamp.xy;
	float far = abs(away.x);
	float high = band_high(far) + OPENS * far;
	float soft = 16.0 + 0.3 * far;
	float on = looked_at(away, lamp.z) * (1.0 - smoothstep(high - soft, high + soft, abs(away.y)));
	on /= 1.0 + far * far / (REACH * REACH);
	on *= mix(ROUND_IT, 1.0, band_on(vec2(far, away.y)));
	on *= mix(0.36, 1.0, smoothstep(CALM.x, CALM.y, length(away)));
	on = max(on, 0.24 * (1.0 - smoothstep(AROUND.x, AROUND.y, length(away))));
	return lamp.w * on * mix(FLOOR.x, 1.0, smoothstep(0.0, FLOOR.y, -p.y));
}
