shader_type canvas_item;
render_mode blend_disabled;

#define NOTHING_IN_FRONT
#include "res://assets/shaders/depth/vista_plane.gdshaderinc"

uniform sampler2D wall_tex : filter_nearest, repeat_enable;
// grey is neutral, darker breaks the wall open first, lighter holds it longer
uniform sampler2D erosion : filter_nearest, repeat_enable, hint_default_black;
uniform float ragged = 0.35;
uniform float brightness = 0.62;
uniform vec3 rim_color : source_color = vec3(0.13, 0.125, 0.23);
// how dark the corners get where the wall meets the rock
uniform float contact_shadow = 0.3;

bool stands(vec2 q) {
	float grain = texelFetch(erosion, ivec2(mod(q, vec2(textureSize(erosion, 0)))), 0).r;
	return front_at(q / near_scale).b + (grain - 0.5) * ragged * 2.0 >= 0.5;
}

vec4 art(vec2 q) {
	if (!stands(q)) {
		return vec4(0.0);
	}
	vec4 stone = texelFetch(wall_tex, ivec2(mod(q, vec2(textureSize(wall_tex, 0)))), 0);
	bool rim = !stands(q - vec2(0.0, 1.0)) || !stands(q - vec2(sign(light_slope.x), 0.0));
	vec3 color = rim ? rim_color : stone.rgb * brightness;
	return vec4(color * (1.0 - contact_shadow * smoothstep(0.9, 1.0, front_at(q / near_scale).b)), stone.a);
}

#include "res://assets/shaders/depth/vista_face.gdshaderinc"

void fragment() {
	COLOR = face_at(floor(texel) + 0.5);
	if (COLOR.a < 0.5) {
		discard;
	}
}
