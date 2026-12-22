shader_type canvas_item;

#include "res://ui/title_word/word_light.gdshaderinc"

// red: when the light gets there, green: how much of it an edge carries
uniform sampler2D ways : filter_nearest;
uniform vec3 night = vec3(0.36, 0.4, 0.52);
uniform vec3 faint : source_color = vec3(0.29, 0.44, 0.84);
uniform vec3 full : source_color = vec3(0.93, 0.95, 1.0);

void fragment() {
	vec2 way = texture(ways, UV).rg;
	float here = lit(way.r);
	float wave = echo(way.r) * here;
	COLOR.rgb *= mix(night, vec3(1.0), here) + 0.18 * wave;
	float edge = way.g * (here + 0.8 * head(way.r) + 0.7 * wave);
	float white = pow(clamp((edge - 0.28) / 0.62, 0.0, 1.0), 1.1);
	COLOR.rgb = mix(COLOR.rgb, mix(faint, full, white), min(edge * 3.0, 1.0));
}
