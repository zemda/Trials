shader_type canvas_item;
// a group of black shapes, the farther from the wall the softer

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float dark = 0.8;
// px
uniform float soft = 6.0;

const int TAPS = 20;

varying vec2 wide;
varying vec2 place;

void vertex() {
	wide = abs((SCREEN_MATRIX * CANVAS_MATRIX * vec4(1.0, 1.0, 0.0, 0.0)).xy) * 0.5;
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 texel = floor(place);
	float turn = fract(sin(dot(texel, vec2(12.9898, 78.233))) * 43758.5453) * TAU;
	float cover = 0.0;
	for (int i = 0; i < TAPS; i++) {
		float way = sqrt((float(i) + 0.5) / float(TAPS));
		float angle = float(i) * 2.399963 + turn;
		cover += textureLod(screen_texture, SCREEN_UV + vec2(cos(angle), sin(angle)) * way * soft * wide, 0.0).a;
	}
	COLOR = vec4(vec3(0.0), dark * cover / float(TAPS));
}
