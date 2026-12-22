shader_type canvas_item;
render_mode blend_add;

uniform vec3 light : source_color = vec3(1.0, 0.62, 0.28);
uniform float strength = 0.3;

varying flat float share;

void vertex() {
	share = COLOR.a;
}

void fragment() {
	vec2 away = UV * 2.0 - 1.0;
	float near = max(1.0 - dot(away, away), 0.0);
	float grain = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy * 0.5), vec2(0.06711056, 0.00583715))));
	COLOR = vec4(light * floor(near * near * strength * share * 64.0 + grain) / 64.0, 1.0);
}
