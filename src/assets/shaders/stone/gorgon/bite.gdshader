shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform vec3 warns : source_color = vec3(1.0, 0.13, 0.10);
uniform vec3 ward : source_color = vec3(0.55, 1.0, 0.82);

instance uniform float filled = 0.0;
instance uniform float wards = 0.0;

void fragment() {
	vec4 form = texture(TEXTURE, UV);
	float far = form.r * 2.0;
	float dark = smoothstep(1.35 - 0.3 * filled, 0.75 * filled, far) * (0.55 + 0.4 * filled);
	float rim = smoothstep(0.17, 0.05, abs(far - 1.0));
	float over = form.g * (0.10 + 0.35 * filled * filled);
	vec3 light = mix(warns * (rim * 0.95 + over), ward * (rim * 1.2 + form.g * 0.7), wards);
	COLOR = vec4(light, max(dark * step(far, 1.6), rim));
}
