shader_type canvas_item;

// px of one length of the drawing
uniform float one_length = 96.0;
// px of the tongue that are in the mouth
instance uniform float slide = 0.0;

void fragment() {
	COLOR = texture(TEXTURE, vec2(UV.x + slide / one_length, UV.y));
}
