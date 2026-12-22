shader_type canvas_item;
// the pile swallows the light, the lamps at its foot draw pools into it

uniform vec3 lamp : source_color = vec3(1.0, 0.66, 0.36);
uniform float lamps_every = 72.0;
// px from its bar to the floor
uniform float drop = 370.0;
uniform float flare = 0.0;

varying vec2 place;

float hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 way = smoothstep(0.0, 1.0, fract(at));
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), way.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), way.x), way.y);
}

void vertex() {
	place = VERTEX;
}

void fragment() {
	vec2 texel = UV * vec2(textureSize(TEXTURE, 0));
	float pile = hash(floor(texel * vec2(2.0, 1.1))) - 0.5;
	float nap = noise(texel * vec2(0.5, 0.045)) + 0.5 * noise(texel * vec2(1.3, 0.16)) - 0.75;
	float worn = noise(texel * vec2(0.021, 0.034) + 7.0);
	float low = clamp(place.y / drop, 0.0, 1.0);
	float beside = 0.62 + 0.38 * cos((place.x + 8.0) / lamps_every * TAU);
	float pool = pow(low, 5.0) * beside * (1.0 + flare);
	vec3 cloth = COLOR.rgb * (1.0 + 0.24 * pile + 0.34 * nap) * mix(0.82, 1.1, worn);
	cloth *= 1.0 + 1.35 * pool * lamp;
	COLOR.rgb = cloth / (1.0 + 0.4 * cloth * cloth);
}
