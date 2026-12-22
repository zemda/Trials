shader_type canvas_item;
// rain in the light of a lightning, brighter the nearer it falls

// seconds of air
uniform float clock = 0.0;
uniform float trunk = 0.0;
// px per second, the slope is only drawn
uniform vec2 fall = vec2(82.0, 450.0);
uniform float high = 560.0;
uniform float wide = 110.0;
uniform vec4 tone : source_color = vec4(0.62, 0.86, 0.68, 0.85);

varying float near;

void vertex() {
	vec2 from = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	float middle = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).y;
	float y = from.y + fall.y * clock * (1.0 + 0.3 * (INSTANCE_CUSTOM.x - 0.5));
	y = middle + mod(y - middle + high * 0.5, high) - high * 0.5;
	near = 1.0 - abs(from.x - trunk) / wide;
	VERTEX.x += VERTEX.y * fall.x / fall.y;
	VERTEX.y += floor(y) - from.y;
}

void fragment() {
	COLOR = vec4(tone.rgb * (0.7 + 0.5 * step(0.5, UV.y)), tone.a * floor(near * 5.0) / 5.0);
}
