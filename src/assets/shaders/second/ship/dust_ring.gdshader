shader_type canvas_item;

// a ring of air with the dust it drags along: the line in front is exact, all behind it is torn
uniform float radius = 0.0;
uniform float strength = 1.0;
uniform vec4 crest : source_color = vec4(0.953, 0.937, 0.69, 1.0);
uniform vec4 lit : source_color = vec4(0.62, 0.45, 0.27, 1.0);
uniform vec4 shaded : source_color = vec4(0.2, 0.135, 0.085, 1.0);
uniform float trail = 50.0;
uniform float puffs = 30.0;

varying vec2 along;

void vertex() {
	along = VERTEX;
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.103));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

// goes round after `wide` cells
float soft(vec2 p, float wide) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, p - i);
	float left = mod(i.x, wide);
	float right = mod(i.x + 1.0, wide);
	return mix(mix(hash(vec2(left, i.y)), hash(vec2(right, i.y)), f.x), mix(hash(vec2(left, i.y + 1.0)), hash(vec2(right, i.y + 1.0)), f.x), f.y);
}

float cloud(float turn, float behind) {
	return 0.62 * soft(vec2(turn * puffs, behind * 0.055), puffs) + 0.38 * soft(vec2(turn * puffs * 3.0, behind * 0.13 + 7.0), puffs * 3.0);
}

void fragment() {
	vec2 size = fwidth(along) / fwidth(UV);
	vec2 at = floor((UV - 0.5) * size) + 0.5;
	float far = length(at);
	float behind = radius - far;
	if (behind < 0.0 || behind > trail) {
		discard;
	}
	if (behind < 2.0) {
		COLOR = vec4(crest.rgb, strength);
	} else {
		float turn = atan(at.y, at.x) / TAU + 0.5;
		float dither = hash(at + 11.0) * 0.16;
		float thick = cloud(turn, behind);
		float body = 1.0 - behind / trail;
		float full = pow(body, 1.4) * 1.5 - thick * 1.15 + dither;
		// what the fire in its middle reaches is bright, the outside of a puff dark
		float light = clamp((cloud(turn, behind + 5.0) - thick) * 2.6 + 0.42 + 0.3 * body + dither, 0.0, 1.0);
		vec2 chip = vec2(floor(turn * floor(far * 1.6)), floor(behind / 2.0));
		bool flies = hash(chip + 3.0) > 0.985 && behind > 3.0 && body > 0.2;
		if (full < 0.12 && !flies) {
			discard;
		}
		COLOR.rgb = flies ? crest.rgb * 0.72 : mix(shaded.rgb, lit.rgb, floor(light * 5.0 + 0.5) / 5.0);
		COLOR.a = (flies ? 0.9 : floor(clamp(full, 0.0, 0.85) * 5.0 + 0.5) / 5.0) * strength;
	}
}
