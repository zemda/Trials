uniform sampler2D heat : filter_linear, repeat_disable;
// texel the light comes from
uniform vec2 deep;
uniform float speed = 2400.0;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
// s since the beat
uniform float age = 9.0;
uniform float sleep : hint_range(0.0, 0.3) = 0.1;
uniform float breath = 7.0;

const float RISE = 0.08;
const float HOLD = 0.3;
const float GONE = 0.55;
const float GLIMMER = 2.4;

// a drawing with the light of the beat behind it, through is how much of it the skin lets out
vec3 lit_from_behind(vec3 own, float through, vec2 texel) {
	float far = distance(texel, deep);
	float late = age - far / speed;
	float rise = smoothstep(0.0, RISE, late);
	float beat = rise * (1.0 - smoothstep(HOLD, GONE, late)) * strength;
	float glimmer = 0.2 * rise * (1.0 - smoothstep(GONE, GLIMMER, late)) * strength;
	float wave = sin((TIME / breath - far / 900.0) * TAU);
	float asleep = sleep * wave * wave * step(0.0, wave) * strength;
	float dim = 0.45 * beat * (1.0 - smoothstep(0.4, 0.75, own.g));
	return own * (1.0 - dim) + texture(heat, vec2(through * max(max(beat, glimmer), asleep), 0.5)).rgb;
}
