// what the drawing names, the first is a hole
uniform vec4 tones[64] : source_color;
// half as big as the drawing: red lets the light through, green is slime
uniform sampler2D thin : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D heat : filter_linear, repeat_disable;
// texel the light comes from
uniform vec2 deep;
uniform float speed = 6000.0;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
// s since the beat
uniform float age = 9.0;
uniform float grain : hint_range(0.0, 1.0) = 0.24;

const float RISE = 0.08;
const float HOLD = 0.3;
const float GONE = 0.55;
const float GLIMMER = 2.4;

vec4 tone(float name) {
	return tones[int(name * 255.0 + 0.5)];
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float lumps(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = p - cell;
	f *= f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0)), f.x), f.y);
}

// drift is how far the sheet has moved past the view
vec3 hide(vec3 own, vec2 below, vec2 texel, vec2 drift) {
	float late = age - distance(texel, deep) / speed;
	float rise = smoothstep(0.0, RISE, late);
	float beat = rise * (1.0 - smoothstep(HOLD, GONE, late));
	float glimmer = 0.2 * rise * (1.0 - smoothstep(GONE, GLIMMER, late));
	float rough = 0.55 * lumps(texel / 2.6) + 0.45 * hash(texel);
	float drop = lumps(texel * vec2(0.23, 0.6) + drift * 0.035);
	float wet = below.g * (smoothstep(0.35, 0.95, drop) * 1.1 - 0.45);
	vec3 color = own * (1.0 + grain * (rough - 0.5)) * (1.0 + wet) * (1.0 - 0.45 * beat * strength);
	return color + texture(heat, vec2(below.r * max(beat, glimmer) * strength, 0.5)).rgb;
}
