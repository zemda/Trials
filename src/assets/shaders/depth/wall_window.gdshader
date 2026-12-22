shader_type canvas_item;
render_mode blend_disabled;

#define NOTHING_IN_FRONT
#include "res://assets/shaders/depth/vista_plane.gdshaderinc"

// solid texels are the frame, faint ones the opening, the wall stays under empty ones
uniform sampler2D picture : filter_nearest;
uniform vec2 corner;

vec4 texel_at(vec2 q) {
	ivec2 at = ivec2(floor(q - corner));
	return any(lessThan(at, ivec2(0))) || any(greaterThanEqual(at, textureSize(picture, 0))) ? vec4(0.0) : texelFetch(picture, at, 0);
}

bool stands(vec2 q) {
	float alpha = texel_at(q).a;
	return alpha < 0.1 || alpha > 0.5;
}

vec4 art(vec2 q) {
	return stands(q) ? texel_at(q) : vec4(0.0);
}

#include "res://assets/shaders/depth/vista_face.gdshaderinc"

void fragment() {
	vec2 q = floor(texel) + 0.5;
	if (texel_at(q).a < 0.1) {
		discard;
	}
	COLOR = face_at(q);
}
