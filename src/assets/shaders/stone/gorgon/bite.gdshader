shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// The shadow of a head that comes down: it gets darker and sharper until it bites.
// Its picture: r how far from the middle, 1 at half its range, g the light over the rim.

uniform vec3 warns : source_color = vec3(1.0, 0.13, 0.10);
// the light of his shield
uniform vec3 ward : source_color = vec3(0.55, 1.0, 0.82);

// 0 it has just seen him, 1 it bites
instance uniform float filled = 0.0;
// 1 his ward would stop it now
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
