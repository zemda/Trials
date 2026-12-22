shader_type canvas_item;
// a figure drawn into a picture, cut out of wood

uniform vec3 light : source_color = vec3(0.66, 0.52, 0.36);
uniform vec3 dark : source_color = vec3(0.24, 0.16, 0.105);
uniform vec3 cut : source_color = vec3(0.06, 0.036, 0.024);
// the grain goes with it
uniform vec2 held_at;
// drawn limb by limb without a picture, then each has its own grain
uniform bool by_limb = false;

varying vec2 place;
varying flat vec4 tint;

float hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 way = smoothstep(0.0, 1.0, fract(at));
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), way.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), way.x), way.y);
}

void vertex() {
	tint = COLOR;
	place = by_limb ? VERTEX : (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 raw = texture(TEXTURE, UV);
	vec3 rgb = raw.a > 0.0 ? raw.rgb / raw.a : vec3(0.0);
	float bright = dot(rgb, vec3(0.333));
	float dye = max(max(rgb.r, rgb.g), rgb.b) - min(min(rgb.r, rgb.g), rgb.b);
	vec2 at = place - held_at;
	float grain = noise(vec2(at.x * 1.3 + noise(at * 0.12) * 5.0, at.y * 0.16));
	float fine = noise(at * vec2(2.4, 0.5));
	vec3 wood = mix(dark, light, clamp(0.35 + 0.55 * grain + 0.25 * fine - at.x * 0.012, 0.0, 1.0));
	vec3 tone = dye > 0.25 ? rgb * 0.8 : mix(cut, wood, bright);
	COLOR = vec4(tone, raw.a) * tint;
}
