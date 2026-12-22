shader_type canvas_item;
// sheets out of a log book, the wind under the wave plays with them

// seconds of air
uniform float clock = 0.0;
uniform float kinds = 4.0;
uniform vec3 dark : source_color = vec3(0.05, 0.10, 0.075);
uniform vec3 pale : source_color = vec3(0.60, 0.72, 0.58);
uniform vec3 ember : source_color = vec3(0.86, 0.50, 0.18);

varying float side;
varying float glow;

void vertex() {
	vec4 luck = INSTANCE_CUSTOM;
	float t = clock * (0.7 + 0.6 * luck.x) + luck.y * 40.0;
	float turn = luck.z * 6.28 + t * (luck.w - 0.5) * 3.0 + 0.6 * sin(t * 2.3);
	side = cos(t * (2.2 + 2.0 * luck.w) + luck.x * 9.0);
	vec2 corner = VERTEX * vec2(0.8 + 0.4 * luck.z, 0.25 + 0.75 * abs(side));
	VERTEX = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * corner;
	VERTEX += floor(vec2(46.0 * sin(t * 0.9 + luck.w * 6.0), 58.0 * cos(t * 0.63 + luck.x * 6.0) - 14.0 * sin(t * 2.1)));
	UV.y = (UV.y + floor(luck.y * kinds * 0.999)) / kinds;
	glow = 0.6 + 0.4 * sin(t * 17.0);
}

void fragment() {
	vec4 sheet = texture(TEXTURE, UV);
	if (sheet.a < 0.5) {
		discard;
	}
	float lit = floor(sheet.r * (0.55 + 0.45 * side) * 6.0 + 0.5) / 6.0;
	COLOR = vec4(mix(mix(dark, pale, lit), ember * glow, sheet.g), 1.0);
}
