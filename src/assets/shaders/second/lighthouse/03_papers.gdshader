shader_type canvas_item;
// sheets off the keeper's table, the draught of his trapdoor takes them round the room

uniform float clock = 0.0;
uniform vec4 pale : source_color = vec4(0.66, 0.7, 0.55, 1.0);
uniform vec4 dark : source_color = vec4(0.15, 0.2, 0.16, 1.0);

varying float shown;

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	float a = 6.2832 * (clock * (0.17 + 0.1 * own.y) + own.x);
	float lean = 0.7 * sin(a + 6.2832 * own.z);
	shown = cos(2.0 * a + 6.2832 * own.w);
	vec2 at = VERTEX * vec2(1.0, sign(shown) * max(abs(shown), 0.15));
	at = mat2(vec2(cos(lean), sin(lean)), vec2(-sin(lean), cos(lean))) * at;
	VERTEX = at + round(vec2((30.0 + 46.0 * own.z) * cos(a), (8.0 + 15.0 * own.w) * sin(a) + 6.0 * sin(2.0 * a + 6.2832 * own.y)));
}

void fragment() {
	bool written = shown > 0.0 && UV.x > 0.15 && UV.x < 0.8 && fract(UV.y * 5.0) > 0.66;
	float light = floor((0.35 + 0.65 * abs(shown)) * (shown > 0.0 ? 1.0 : 0.6) * 5.0) / 5.0;
	COLOR = vec4(mix(dark.rgb, pale.rgb, light) * (written ? 0.55 : 1.0), 1.0);
}
