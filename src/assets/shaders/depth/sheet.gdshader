shader_type canvas_item;

uniform vec4 tones[64] : source_color;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	COLOR = tint * tones[int(texture(TEXTURE, UV).r * 255.0 + 0.5)];
}
