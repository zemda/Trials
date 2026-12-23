shader_type canvas_item;

uniform float reach = 1.1;
uniform float pace = 1.9;

void vertex() {
	float beat = TIME * pace + UV.y * 9.0 + MODEL_MATRIX[3].x * 0.037;
	VERTEX += vec2(sin(beat * 0.7), sin(beat)) * reach * UV.x;
}
