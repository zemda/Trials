shader_type canvas_item;
// fresh paint, its light lines shine where the lamp is mirrored in them

#include "res://assets/shaders/lamp/lamp.gdshaderinc"

// px round the lamp in which it is mirrored, and how bright
uniform vec2 mirrors = vec2(90.0, 170.0);
uniform float shine = 0.75;

varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	float wet = smoothstep(0.5, 0.8, paint.g);
	vec2 away = (place - lamp.xy) / mirrors;
	float ripple = 0.55 + 0.45 * sin(place.x * 0.41 + TIME * 2.3) * sin(place.x * 0.13 - TIME * 1.4);
	COLOR = vec4(paint.rgb + lamp_color * lamp_power * wet * shine * ripple * exp(-dot(away, away)), paint.a);
}
