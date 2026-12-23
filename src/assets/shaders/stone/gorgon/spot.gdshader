shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// A disc of bronze in the marble. Its picture: r how bright the metal is painted, 0 is no metal, g what shines of it, b the light over it.

uniform vec3 bronze : source_color = vec3(0.44, 0.36, 0.22);
uniform vec3 gold : source_color = vec3(1.0, 0.72, 0.30);
// how much it gleams while her eyes are shut
uniform float rests = 0.32;

// 1 her look is about to fall on it
instance uniform float gleam = 0.0;

void fragment() {
	vec3 form = texture(TEXTURE, UV).rgb;
	float disc = step(0.01, form.r);
	float runs = 0.8 + 0.2 * sin(TIME * 11.0 - UV.y * 9.0);
	float lit = max(gleam, rests * (0.8 + 0.2 * sin(TIME * 1.9)));
	vec3 metal = mix(bronze, gold, lit * form.g) * form.r * (1.0 + 0.9 * lit * form.g);
	COLOR = vec4(metal + gold * form.b * lit * runs, disc);
}
