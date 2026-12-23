shader_type canvas_item;

// the front is at the right end of the rectangle, whichever way that is turned
uniform vec4 deep : source_color = vec4(0.01, 0.05, 0.04, 0.97);
uniform vec4 glass : source_color = vec4(0.06, 0.3, 0.22, 0.9);
uniform vec4 crest : source_color = vec4(0.88, 1.0, 0.95, 1.0);
uniform float thickness = 150.0;
// px in which the side at the bottom of the rectangle swells and drips
instance uniform float surface = 0.0;

varying vec2 along;

void vertex() {
	along = VERTEX;
}

float hash(float n) {
	return fract(sin(n * 127.1 + 311.7) * 43758.5453);
}

float ragged(float y, float size) {
	float row = floor(y / size);
	return mix(hash(row), hash(row + 1.0), smoothstep(0.0, 1.0, fract(y / size)));
}

float swell(float x) {
	return (sin(x * 0.085 + TIME * 2.6) + sin(x * 0.031 - TIME * 1.5)) * 0.25 + 0.5;
}

// each grows out of its own spot, falls and starts anew
float drop(vec2 at) {
	float cell = floor(at.x / 26.0);
	float age = fract(TIME * mix(0.25, 0.5, hash(cell)) + hash(cell + 40.0));
	float from_middle = abs(at.x - (cell + mix(0.3, 0.7, hash(cell + 80.0))) * 26.0);
	float end = surface * mix(0.3, 1.0, age * age);
	if (hash(cell + 120.0) < 0.35) {
		return 0.0;
	}
	float bulb = 3.5 - length(vec2(from_middle, (at.y - end + 3.5) * 0.7));
	float neck = mix(3.5, 0.5, clamp(at.y / end, 0.0, 1.0)) - from_middle;
	return at.y < end - 3.5 ? max(neck, bulb) : bulb;
}

void fragment() {
	vec2 size = fwidth(along) / fwidth(UV);
	vec2 at = floor(UV * size);
	float back = size.x - at.x;
	float line = floor(ragged(along.y, 11.0) * 5.0 + ragged(along.y + 90.0, 37.0) * 7.0);
	if (back < line) {
		discard;
	}
	float inside = back - line;
	float light = exp(-inside / thickness * 3.0);
	vec4 water = mix(deep, glass, light);
	float vein = step(0.93, fract(ragged(along.y * 0.6 + inside * 0.35, 23.0) + inside * 0.013)) * light * 0.35;
	water.rgb += crest.rgb * vein;
	if (surface > 0.0) {
		float below = at.y - size.y + surface;
		float edge = swell(along.x) * surface * 0.5 - below;
		float hangs = max(edge, below > 0.0 ? drop(vec2(floor(along.x), below)) : 0.0);
		if (hangs <= 0.0) {
			discard;
		}
		water = mix(water, vec4(glass.rgb * 1.8, 1.0), exp(-hangs / 7.0));
		inside = min(inside, hangs + 0.6);
	}
	COLOR = inside < 2.0 ? crest : (inside < 4.0 ? mix(water, crest, 0.35) : water);
}
