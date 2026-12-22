shader_type canvas_item;
// what keeps breaking off the underside of a thing in the air

uniform float clock = 0.0;
uniform float gravity = 420.0;
// seconds a crumb is seen
uniform float lasts = 0.75;
uniform vec4 tone : source_color = vec4(0.36, 0.46, 0.4, 1.0);

varying float size;

void vertex() {
	float times = clock / (lasts * (1.0 + INSTANCE_CUSTOM.y)) + INSTANCE_CUSTOM.x;
	float t = fract(times) * lasts;
	size = floor(1.0 + 2.6 * INSTANCE_CUSTOM.z * (1.0 - 0.5 * t / lasts));
	VERTEX *= size;
	VERTEX += floor(vec2((INSTANCE_CUSTOM.w - 0.5) * 60.0 * t, 0.5 * gravity * t * t));
}

void fragment() {
	COLOR = vec4(tone.rgb * (UV.x + UV.y < 1.0 ? 1.0 : 0.55), 1.0);
}
