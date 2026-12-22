shader_type canvas_item;
render_mode blend_add;

uniform vec3 tint : source_color = vec3(1.0, 0.62, 0.24);
uniform float strength = 0.34;
uniform float flare = 0.0;

void vertex() {
	float time = TIME + COLOR.r * 40.0;
	COLOR.g = 0.86 + 0.08 * sin(time * 7.3) * sin(time * 3.1) + 0.06 * sin(time * 17.0);
}

void fragment() {
	float light = texture(TEXTURE, UV).a;
	COLOR = vec4(tint * light * strength * COLOR.g * (1.0 + flare), 1.0);
}
