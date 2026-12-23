shader_type canvas_item;

uniform float clock = 0.0;
uniform float drop = 120.0;
uniform float speed = 60.0;
uniform float quicker = 1.6;
uniform float slant = 0.0;
uniform float spread = 6.0;
uniform vec4 pale : source_color = vec4(0.33, 0.62, 0.47, 1.0);
uniform vec4 deep : source_color = vec4(0.10, 0.25, 0.18, 1.0);

varying flat vec4 tone;

void vertex() {
	vec4 luck = INSTANCE_CUSTOM;
	float way = fract(luck.x + clock * speed * (0.75 + 0.5 * luck.y) / abs(drop));
	float far = way * (1.0 + quicker * way) / (1.0 + quicker);
	VERTEX = VERTEX * vec2(1.0, 1.0 + 2.0 * way * step(0.0, drop)) + floor(vec2((slant + (luck.z - 0.5) * 2.0 * spread) * far, drop * far));
	tone = mix(deep, pale, step(0.55, luck.w) * (1.0 - 0.6 * way));
}

void fragment() {
	COLOR = tone;
}
