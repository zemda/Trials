shader_type canvas_item;

// the link is only a shape: its own dark metal would be lost under the ghost tint
const float BRIGHTNESS = 0.85;

varying vec4 drawn;

void vertex() {
	drawn = COLOR;
}

void fragment() {
	COLOR = vec4(drawn.rgb * BRIGHTNESS, drawn.a * texture(TEXTURE, UV).a);
}
