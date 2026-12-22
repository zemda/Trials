shader_type canvas_item;
// a chain as long as you like, it ends at the wheel it runs over

uniform float wheel_at = -100000.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	if (world.y < wheel_at) {
		discard;
	}
}
