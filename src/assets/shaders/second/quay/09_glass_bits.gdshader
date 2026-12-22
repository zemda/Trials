shader_type canvas_item;
// splinters that keep jumping off a roof about to burst, each up and down again in its own time

uniform float clock = 0.0;
uniform float gravity = 420.0;
// px per second, slowest and fastest
uniform vec2 thrown = vec2(90.0, 250.0);
uniform float fan = 0.9;
uniform vec4 dark : source_color = vec4(0.05, 0.17, 0.13, 1.0);
uniform vec4 pale : source_color = vec4(0.62, 0.84, 0.73, 1.0);

// px it is wide and high, and how much it shines
varying flat vec3 pane;

void vertex() {
	vec4 luck = INSTANCE_CUSTOM;
	float up = mix(thrown.x, thrown.y, luck.y * luck.y);
	float lasts = 2.0 * up / gravity;
	float t = fract(clock / (lasts * (1.15 + luck.w)) + luck.x) * lasts * (1.15 + luck.w);
	float turn = luck.z * 6.28 + t * (luck.w - 0.5) * 16.0;
	float roll = cos(luck.x * 40.0 + t * (4.0 + 7.0 * luck.z));
	vec2 corner = VERTEX * vec2(0.5 + 0.8 * luck.w, 0.25 + 0.75 * abs(roll));
	pane = vec3(abs(corner) * 2.0, floor(abs(roll) * 4.0) / 4.0);
	corner *= t < lasts ? 1.0 : 0.0;
	VERTEX = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * corner + floor(vec2((luck.z - 0.5) * fan * up * t, 0.5 * gravity * t * t - up * t));
}

void fragment() {
	// px from its three sides
	vec3 off = vec3(UV.x, UV.y * 0.9 + 0.1 - UV.x, 1.75 - UV.x - UV.y) * pane.xxy;
	if (min(off.y, off.z) < 0.0) {
		discard;
	}
	COLOR = mix(dark, pale, min(off.x, off.y) < 1.0 || pane.z > 0.9 ? 1.0 : pane.z * 0.5);
}
