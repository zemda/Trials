shader_type canvas_item;

#include "res://assets/shaders/herd/in_front.gdshaderinc"

uniform sampler2D fog_noise : filter_linear, repeat_enable;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float torn = texture(fog_noise, world * vec2(0.0031, 0.0083) + vec2(TIME * 0.017, 0.0)).r * 2.0 - 1.0;
	COLOR.a *= mix(1.0, shut_at(world, torn), clamp(him.z / 150.0, 0.0, 1.0));
}
