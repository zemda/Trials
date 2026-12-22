shader_type canvas_item;

// a ring of air round the middle of the rectangle, the rays behind its front point away from where it came from
uniform float radius = 0.0;
uniform float strength = 1.0;
uniform vec4 crest : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 air : source_color = vec4(0.72, 0.8, 0.84, 0.5);
uniform float trail = 44.0;
uniform float rays = 120.0;

varying vec2 along;

void vertex() {
	along = VERTEX;
}

float hash(float n) {
	return fract(sin(n * 127.1 + 311.7) * 43758.5453);
}

void fragment() {
	vec2 size = fwidth(along) / fwidth(UV);
	vec2 at = floor((UV - 0.5) * size) + 0.5;
	float behind = radius - length(at);
	if (behind < 0.0 || behind > trail) {
		discard;
	}
	float ray = floor((atan(at.y, at.x) / TAU + 0.5) * rays);
	float reach = trail * (0.25 + 0.75 * hash(ray));
	float body = behind < reach ? pow(1.0 - behind / reach, 1.5) : 0.0;
	vec4 seen = vec4(air.rgb, air.a * body * (0.55 + 0.45 * hash(ray + 71.0)));
	COLOR = behind < 2.0 ? crest : seen;
	COLOR.a *= strength;
}
