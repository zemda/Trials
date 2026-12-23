// his lamp and those of his old selves: where the eyes are, where they look from -1 to 1, how bright they burn, those that are out stand last
uniform vec4 lamps[4];

// px a lamp is high at the eyes, and how much higher it gets with each px
const float SLIT = 38.0;
const float OPENS = 0.6;
// px after which half of it is left
const float REACH = 430.0;
// the little that falls beside it, from px to px
const vec2 AROUND = vec2(16.0, 120.0);
// px round him where it is held back, so that he stays the brightest
const vec2 CALM = vec2(20.0, 170.0);
// how much is left of it at the floor, behind guards and spears, and px over the floor from which it is whole
const vec2 FLOOR = vec2(0.3, 120.0);

float lamp_on(vec2 p, vec4 lamp) {
	vec2 away = p - lamp.xy;
	float ahead = away.x * lamp.z;
	float far = max(ahead, 0.0);
	float high = SLIT + OPENS * far;
	float soft = 16.0 + 0.3 * far;
	float on = smoothstep(-24.0, 40.0, ahead) * (1.0 - smoothstep(high - soft, high + soft, abs(away.y)));
	on /= 1.0 + far * far / (REACH * REACH);
	on *= mix(0.36, 1.0, smoothstep(CALM.x, CALM.y, length(away)));
	on = max(on, 0.24 * (1.0 - smoothstep(AROUND.x, AROUND.y, length(away))));
	return lamp.w * on * mix(FLOOR.x, 1.0, smoothstep(0.0, FLOOR.y, -p.y));
}
