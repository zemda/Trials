// the cloth in yarns, a strip is woven row by row from one side
uniform sampler2D picture : filter_nearest, repeat_disable;
// px of a yarn
uniform float cell = 1.0;
uniform float hem = 32.0;
uniform float strip = 112.0;
uniform float lag = 4.6;
// how far the lowest row of every strip is and where it runs
uniform vec3 fronts = vec3(0.0);
uniform vec3 ways = vec3(1.0, -1.0, 1.0);
// rows that are wound up
uniform float wound = 0.0;
// what its hem is cut from and the row there it begins at, from below
uniform sampler2D below : filter_nearest, repeat_disable;
uniform int below_from = 0;
// a picture nobody has woven stays dark
uniform float dye = 1.0;
uniform float below_dye = 1.0;
// yarns between which its hem is torn out
uniform vec2 torn = vec2(0.0);
// rows one shuttle lays
const float SHUTTLE = 8.0;

varying vec2 place;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

// strip a yarn is in and its row there, below 0 is the hem
vec2 row_of(vec2 c) {
	float row = float(textureSize(picture, 0).y) - 1.0 - c.y - hem;
	float k = floor(row / strip);
	return vec2(k, row - k * strip);
}

// yarns between this one and the end of its row, below 0 it is bare
float laid(vec2 c) {
	vec2 at = row_of(c);
	if (at.x < 0.0) {
		// every row ends elsewhere, some as a single long thread
		vec2 ends = torn + vec2(1.0, -1.0) * (9.0 * vec2(hash(c.y), hash(c.y + 57.0)) + 16.0 * step(0.8, vec2(hash(c.y + 13.0), hash(c.y + 71.0))));
		return c.x > ends.x && c.x < ends.y ? -1000.0 : 1000.0;
	}
	if (at.x > 2.0) {
		return -1000.0;
	}
	int k = int(at.x);
	float along = ways[k] > 0.0 ? c.x : float(textureSize(picture, 0).x) - 1.0 - c.x;
	return fronts[k] - lag * SHUTTLE * floor(at.y / SHUTTLE) - 1.5 * mod(at.y, SHUTTLE) - along;
}

vec3 yarn_at(vec2 c) {
	return row_of(c).x < 0.0 ? texelFetch(below, ivec2(c) - ivec2(0, below_from), 0).rgb * below_dye : texelFetch(picture, ivec2(c), 0).rgb * dye;
}
