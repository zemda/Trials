shader_type canvas_item;
// a thing in the light of the lamp, its normal texture says where it looks

#include "res://assets/shaders/lamp/lamp.gdshaderinc"

// px it is in front of the player, less than nothing behind him
uniform float depth = -60.0;

varying vec2 place;
varying vec2 right;
varying vec2 down;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	right = normalize((MODEL_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xy);
	down = normalize((MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xy);
}

void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	if (paint.a < 0.5) {
		discard;
	}
	vec3 own = facing_viewer(texture(NORMAL_TEXTURE, UV).rg);
	vec3 normal = vec3(right * own.x + down * own.y, own.z);
	COLOR = vec4(paint.rgb * COLOR.rgb * lamplight(place, depth, normal, lamp_dither(floor(UV / TEXTURE_PIXEL_SIZE))), 1.0);
}
