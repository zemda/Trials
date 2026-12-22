shader_type canvas_item;

// the front is at the right end of the rectangle, whichever way that is turned
uniform vec4 deep : source_color = vec4(0.01, 0.05, 0.04, 0.97);
uniform vec4 glass : source_color = vec4(0.06, 0.3, 0.22, 0.9);
uniform vec4 crest : source_color = vec4(0.88, 1.0, 0.95, 1.0);
uniform float thickness = 150.0;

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
	COLOR = inside < 2.0 ? crest : (inside < 4.0 ? mix(water, crest, 0.35) : water);
}
