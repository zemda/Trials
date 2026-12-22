shader_type canvas_item;
// a hill of water that runs with what lies on it: long behind, steep in front, foam and streaks run down its sides

uniform float clock;
uniform vec4 tones[8] : source_color;
// px from the left edge: where the hill begins, is level, and breaks
uniform vec4 hill = vec4(0., 205., 385., 452.);
uniform float level = 38.;
// px a second the water stays behind
uniform float runs = 190.;
// seconds, so that the water before the roof is not the water behind it
uniform float late = 0.;
// px, where every streak comes from
uniform vec2 source = vec2(290., -74.);
// px below the crest, from there on the water before the roof covers it
uniform float deep = 1000.;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * .1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3. - 2. * f);
	return mix(mix(hash(i), hash(i + vec2(1., 0.)), f.x), mix(hash(i + vec2(0., 1.)), hash(i + vec2(1., 1.)), f.x), f.y);
}

float bayer(vec2 at) {
	ivec2 c = ivec2(mod(at, 4.));
	const float order[16] = {0., 8., 2., 10., 12., 4., 14., 6., 3., 11., 1., 9., 15., 7., 13., 5.};
	return (order[c.y * 4 + c.x] + .5) / 16.;
}

void fragment() {
	vec2 at = floor(UV * vec2(460., 184.));
	float now = clock + late;
	float run = at.x + now * runs;
	float behind = smoothstep(hill.x, hill.y, at.x);
	float ahead = 1. - smoothstep(hill.z, hill.w, at.x);
	float claw = 1. - abs(noise(vec2(run * .031, now * .4)) * 2. - 1.);
	float ragged = 9. * claw * claw * claw + 5. * noise(vec2(run * .09, now * 1.3)) + 3. * noise(vec2(run * .23, 4.));
	float down = at.y - level - 8. + ragged - (1. - behind) * 142. - (1. - sqrt(ahead)) * 150.;
	if (down < 0. || down > deep) {
		discard;
	}

	vec2 way = at - source;
	float far = length(way);
	float side = atan(way.x, way.y) * 230.;
	float warp = .7 * noise(at * .022);
	float light = exp(-down / 34.);
	float veil = noise(vec2(side * .05 + warp, far * .012 - now * .6)) * .46 + noise(vec2(side * .16, far * .022 - now * 1.2)) * .32 + noise(vec2(side * .45, far * .05 - now * 2.2)) * .22;
	float tone = .045 + .47 * veil + light * (.02 + .30 * veil) - .09 * smoothstep(50., 150., down);
	float thread = abs(noise(vec2(side * .115 + warp, far * .014 - now * .8)) - .5);
	tone += (.10 + .16 * light) * (1. - smoothstep(0., .045, thread));

	// foam is a net: the crest lets it go, the way down tears it open
	float torn = smoothstep(.22, .80, noise(vec2(side * .040 + 3., far * .017 - now * .7)) + .30 * light + .18 * (1. - ahead) + .10 * (1. - behind));
	float wide = .012 + torn * (.045 + .20 * exp(-down / 16.));
	float net = 1. - smoothstep(0., wide, abs(noise(vec2(side * .085 + warp, far * .015 - now * .8)) - .5));
	net = max(net, .85 - .85 * smoothstep(0., wide * .8, abs(noise(vec2(side * .21 + 9., far * .036 - now * 1.5)) - .5)));
	float fine = noise(vec2(side * .8, far * .26 - now * 5.));
	tone += net * (.14 + .30 * torn) * (.45 + .95 * fine) * (.55 + .45 * exp(-down / 70.));
	float bubble = hash(floor(vec2(at.x, at.y + floor(now * 70.)) / 2.));
	tone += step(.962 + .03 * smoothstep(0., 60., down), bubble) * .22 * (.3 + light);
	COLOR = tones[int(clamp(floor(tone * 8. + bayer(at) - .5), 0., 7.))];
}
