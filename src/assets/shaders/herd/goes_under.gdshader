shader_type canvas_item;

// what sinks is dim under the surface and gone further down
uniform float water = 648.0;
uniform float clear = 26.0;

varying float below;

void vertex() {
	below = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y - water;
}

void fragment() {
	if (below > 0.0) {
		COLOR.rgb *= 0.42 * (1.0 - floor(min(below / clear, 1.0) * 5.0) / 5.0);
		COLOR.a *= step(below, clear);
	}
}
