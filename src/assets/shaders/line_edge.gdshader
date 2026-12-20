shader_type canvas_item;

// a dark pixel either side of a thin line sprite, inside its own transparent margin
uniform vec4 edge : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void fragment() {
	if (COLOR.a < 0.5) {
		vec2 side = vec2(TEXTURE_PIXEL_SIZE.x, 0.0);
		float near = texture(TEXTURE, UV + side).a + texture(TEXTURE, UV - side).a;
		COLOR = near > 0.5 ? edge : vec4(0.0);
	}
}
