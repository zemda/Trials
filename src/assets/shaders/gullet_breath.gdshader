shader_type canvas_item;

// flesh that breathes: its flanks go to and fro, its ends stay

uniform float far = 0.022;

varying float phase;

void vertex() {
	phase = MODEL_MATRIX[3].x * 0.05;
}

void fragment() {
	float held = smoothstep(0.02, 0.3, UV.y) * smoothstep(1.0, 0.8, UV.y);
	float wide = 1.0 - far * held * sin(TIME * 1.3 + UV.y * 9.0 + phase);
	COLOR = texture(TEXTURE, vec2((UV.x - 0.5) * wide + 0.5, UV.y)) * COLOR;
}
