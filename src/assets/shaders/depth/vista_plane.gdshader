shader_type canvas_item;

#include "res://assets/shaders/depth/vista_plane.gdshaderinc"

// half see-through texels shine by themselves, whatever the light does
uniform sampler2D structure : filter_nearest, repeat_enable, hint_default_transparent;
uniform vec2 art_offset;
// comes again above and below, sideways it always does
uniform bool stacked = true;
uniform float far_scale = 0.74;
uniform int max_steps = 32;
uniform vec3 side_tone : source_color = vec3(0.5);

varying vec2 texel;

void vertex() {
	texel = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec4 art(vec2 q) {
	vec2 at = floor(q - art_offset);
	vec2 size = vec2(textureSize(structure, 0));
	return !stacked && (at.y < 0.0 || at.y >= size.y) ? vec4(0.0) : texelFetch(structure, ivec2(mod(at, size)), 0);
}

void fragment() {
	vec2 q = floor(texel) + 0.5;
	vec4 face = art(q);
	float depth = depth_of(near_scale);
	bool turned_away = false;
	if (face.a < 0.5) {
		vec2 reach = (q - view_center * near_scale) * (near_scale / far_scale - 1.0);
		float count = min(ceil(max(abs(reach.x), abs(reach.y))), float(max_steps));
		bool hit = false;
		for (float i = 1.0; i <= count && !hit; i++) {
			vec2 at = q + reach * i / count;
			if (art(at).a > 0.5) {
				bool sideways = art(vec2(at.x, q.y + reach.y * (i - 1.0) / count)).a > 0.5;
				vec2 normal = sideways ? vec2(-sign(reach.x), 0.0) : vec2(0.0, -sign(reach.y));
				turned_away = dot(normal, light_slope) >= 0.0;
				face = vec4(side_tone * (turned_away ? 0.55 : 1.0), 1.0);
				depth = depth_of(mix(near_scale, far_scale, i / count));
				hit = true;
			}
		}
		if (!hit) {
			discard;
		}
	}
	COLOR = vec4(face.a < 0.9 ? face.rgb : placed(face.rgb, q, depth, turned_away), 1.0);
}
