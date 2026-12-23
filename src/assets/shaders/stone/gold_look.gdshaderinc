// The light out of the eyes of her masks and out of her own: gold in the dust of the halls.

// px after which a third of it is left over what is left of it everywhere
uniform vec2 reach = vec2(230.0, 0.52);
// px of a field with one mote in it
uniform vec2 dusty = vec2(26.0, 17.0);

float dice(float n) {
	n = fract(n * 0.1031);
	n *= n + 33.33;
	return fract(2.0 * n * n);
}

float streak(float y) {
	float i = floor(y);
	float f = fract(y);
	return mix(dice(i), dice(i + 1.0), f * f * (3.0 - 2.0 * f));
}

// how much of it goes y px beside the middle of the look
float ray(float y) {
	return 0.62 * streak(y * 0.16 + sin(TIME * 0.11) * 1.5) + 0.38 * streak(y * 0.47 - TIME * 0.09 + 9.0);
}

float mote(vec2 p) {
	vec2 at = p + vec2(TIME * 5.0, sin(TIME * 0.4 + floor(p.x / dusty.x)) * 3.0 - TIME * 1.5);
	vec2 cell = floor(at / dusty);
	float n = dice(cell.x + cell.y * 57.0);
	vec2 seat = vec2(n, dice(n * 91.7)) * (dusty - 2.0) + 1.0;
	vec2 off = abs(floor(at - cell * dusty) - floor(seat));
	if (off.x + off.y > 0.5) {
		return 0.0;
	}
	return smoothstep(0.35, 1.0, sin(TIME * (0.6 + n) + n * 40.0));
}

vec3 gold(vec3 tint, float hot) {
	return mix(tint * vec3(0.96, 0.84, 1.0), mix(tint, vec3(1.0), 0.25), min(hot, 1.0));
}
