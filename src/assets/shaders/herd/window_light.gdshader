shader_type canvas_item;
render_mode skip_vertex_transform, blend_add;

#include "res://assets/shaders/herd/fog.gdshaderinc"
#include "res://assets/shaders/herd/window_light.gdshaderinc"

uniform float strength = 0.4;
// px it reaches from the windows
uniform float way = 420.0;
uniform float water = 648.0;
// px behind the play plane where it meets the water
uniform float falls_on = 420.0;

// share of it where the fog is thin, above the horizon
uniform float thin = 1.0;

varying flat float share;

void vertex() {
	share = COLOR.a;
	view_center = center_of_view(SCREEN_MATRIX, CANVAS_MATRIX);
	vec2 at = mix(sill.xy, sill.zw, VERTEX.x);
	world = at + normalize(at - lamp) * way * VERTEX.y;
	VERTEX = world;
}

void fragment() {
	vec2 at = floor(world * 2.0) * 0.5;
	float line = view_center.y + (water - view_center.y) * EYE / (EYE + falls_on);
	float under = at.y - line;
	float seen = 1.0;
	if (under > 0.0) {
		// the water has it once more, torn by the waves
		float wave = texture(fog_noise, vec2(at.x * 0.0036 + under * 0.0004, under * 0.17 / (1.0 + under * 0.012) - TIME * 0.05)).r;
		at = vec2(at.x + (wave - 0.5) * (10.0 + under * 0.7), line - under * 1.5);
		seen = smoothstep(150.0, 0.0, under) * (0.1 + 0.95 * smoothstep(0.44, 0.66, wave));
	}
	seen *= mix(thin, 1.0, smoothstep(20.0, 150.0, at.y - view_center.y));
	float noise = shreds(at * vec2(1.0, 0.7), TIME * 1.4);
	float light = window_light(at) * (0.62 + 0.6 * noise) * seen;
	light += window_light(vec2(at.x, line)) * exp(-abs(under + 3.0) * 0.16) * 0.5;
	float fade = smoothstep(way, way * 0.4, length(at - lamp) - length(sill.xy - lamp) * 0.7);
	light = floor(light * fade * shine * strength * share * 48.0 + grain(world)) / 48.0;
	COLOR = vec4(window_color * light, 1.0);
}
