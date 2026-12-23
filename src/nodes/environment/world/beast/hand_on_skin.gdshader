shader_type canvas_item;

instance uniform float down_to = 1000000.0;

varying float y;

void vertex() {
	y = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y;
}

void fragment() {
	if (y > down_to) {
		discard;
	}
}
