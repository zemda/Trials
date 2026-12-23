shader_type canvas_item;

const float BRIGHTNESS = 0.85;

varying vec4 drawn;

void vertex() {
	drawn = COLOR;
}

void fragment() {
	COLOR = vec4(drawn.rgb * BRIGHTNESS, drawn.a * texture(TEXTURE, UV).a);
}
