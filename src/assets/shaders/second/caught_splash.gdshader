shader_type canvas_item;

uniform float clock = 0.0;
uniform float frames = 5.0;
// how often a drop hits the same spot, per second, and how long its crown stands
uniform vec2 often = vec2(0.8, 1.7);
uniform float lasts = 0.2;
uniform float aside = 12.0;
uniform vec4 tone : source_color = vec4(0.77, 0.86, 0.76, 1.0);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	float rate = mix(often.x, often.y, INSTANCE_CUSTOM.y);
	float times = clock * rate + INSTANCE_CUSTOM.x;
	float frame = floor(fract(times) / (lasts * rate) * frames);
	VERTEX.x += floor((hash(vec2(floor(times), INSTANCE_CUSTOM.z * 91.0)) - 0.5) * aside);
	VERTEX *= frame < frames ? 1.0 : 0.0;
	UV.x = (UV.x + frame) / frames;
}

void fragment() {
	COLOR = texture(TEXTURE, UV) * tone;
}
