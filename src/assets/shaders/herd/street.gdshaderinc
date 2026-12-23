// lamps that still burn in a street under the water, one kerb and then the other
// world x of the first one, 0 lamps when it is off
uniform float street_first = 0.0;
// px to the next one, which stands on the other kerb
uniform float street_gap = 150.0;
// px behind the play plane of the near kerb and the far one
uniform vec2 street_kerbs = vec2(110.0, 260.0);
// world x between which the street lies
uniform vec2 street_between = vec2(0.0);
uniform vec3 street_color : source_color = vec3(0.98, 0.88, 0.44);
// where a bell was struck and how far its ring has come
uniform vec2 street_bell = vec2(0.0, 1.0e6);
const float BELL_FADES = 700.0;

// x from the next lamp of a kerb, and how much of it burns there
vec2 street_lamp(float x, int kerb) {
	float aside = mod(x - street_first - float(kerb) * street_gap + street_gap, street_gap * 2.0) - street_gap;
	float post = x - aside;
	float burns = step(street_between.x, post) * step(post, street_between.y);
	float late = street_bell.y - length(vec2(post - street_bell.x, street_kerbs[kerb]));
	return vec2(aside, burns * (1.0 + 1.6 * step(0.0, late) * exp(-max(late, 0.0) / BELL_FADES)));
}

// bright lines that moving water throws on what stands over it
float street_waves(vec2 at, float time) {
	float one = texture(fog_noise, at * vec2(0.012, 0.016) + vec2(time * 0.023, time * 0.017)).r;
	float other = texture(fog_noise, at * vec2(0.015, 0.011) + vec2(time * -0.019, time * 0.021)).r;
	return smoothstep(0.13, 0.0, abs(one - other));
}

// what of it falls on a thing so many px over the water
float street_below(float x, float over, float row) {
	float light = 0.0;
	for (int kerb = 0; kerb < 2; kerb++) {
		vec2 next = street_lamp(x, kerb);
		float away = 1.0 + (next.x * next.x + over * over * 0.9 + pow(row - street_kerbs[kerb], 2.0) * 0.08) / 5200.0;
		light += next.y / (away * away);
	}
	return light;
}
