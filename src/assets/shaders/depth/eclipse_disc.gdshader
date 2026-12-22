shader_type canvas_item;

// the alpha of the art tells how much of the disc has to be covered before a texel shows, the disc itself always does
uniform vec2 shadow;
uniform float radius = 46.0;
uniform vec3 dark : source_color = vec3(0.05);

void fragment() {
	vec4 art = texture(TEXTURE, UV);
	float covered = 1.0 - clamp(length(shadow) / (2.0 * radius), 0.0, 1.0);
	if (art.a < 1.0 - covered) {
		discard;
	}
	vec2 at = floor(UV / TEXTURE_PIXEL_SIZE) + 0.5 - 0.5 / TEXTURE_PIXEL_SIZE;
	bool gone = length(at) < radius && length(at - shadow) < radius;
	COLOR = vec4(gone ? dark : art.rgb, 1.0);
}
