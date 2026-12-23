shader_type canvas_item;
// weed under an edge: the root stays, the hem goes with the air

uniform float reach = 3.0;
uniform float pace = 1.3;

void fragment() {
	float x = UV.x / TEXTURE_PIXEL_SIZE.x;
	float swing = sin(TIME * pace + x * 0.045) + 0.5 * sin(TIME * pace * 2.3 + x * 0.11);
	COLOR = texture(TEXTURE, UV + vec2(round(swing * reach * UV.y * UV.y) * TEXTURE_PIXEL_SIZE.x, 0.0));
}
