shader_type canvas_item;
render_mode blend_add;

#include "res://ui/title_word/word_light.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.26, 0.36, 0.67);

void fragment() {
	vec2 way = texture(TEXTURE, UV).rg;
	float here = lit(way.r);
	COLOR = vec4(tint * way.g * (here + 0.7 * head(way.r) + 0.7 * echo(way.r) * here), 1.0);
}
