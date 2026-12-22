#include "res://assets/shaders/depth/place_light.gdshaderinc"

// a plane is drawn in its own texels, one texel is one world pixel on screen
uniform float near_scale = 0.8;
uniform vec2 view_center;
// the two planes in front as they look this frame, they shadow this one
uniform sampler2D caster_0 : filter_linear, repeat_disable, hint_default_transparent;
uniform sampler2D caster_1 : filter_linear, repeat_disable, hint_default_transparent;
uniform vec2 caster_base_0;
uniform vec2 caster_base_1;
uniform float caster_scale_0 = 1.0;
uniform float caster_scale_1 = 1.0;

float cover_of(sampler2D caster, vec2 base, float scale, vec2 at, float depth, vec2 turn) {
	float gap = depth - depth_of(scale);
	vec2 q = (at - light_slope * gap) * scale - base;
	vec2 size = vec2(textureSize(caster, 0));
	vec2 blur = turn * (0.5 + 5.0 * gap);
	return 0.25 * (texture(caster, (q + blur) / size).a + texture(caster, (q - blur) / size).a
		+ texture(caster, (q + 0.5 * vec2(-blur.y, blur.x)) / size).a + texture(caster, (q - 0.5 * vec2(-blur.y, blur.x)) / size).a);
}

float caster_cover(vec2 at, float depth, float threshold) {
	vec2 turn = vec2(cos(threshold * TAU), sin(threshold * TAU));
	return max(cover_of(caster_0, caster_base_0, caster_scale_0, at, depth, turn), cover_of(caster_1, caster_base_1, caster_scale_1, at, depth, turn));
}

// what a colour of the plane looks like in this place, lit and seen through the air in front of it
vec3 placed(vec3 color, vec2 q, float depth, bool turned_away) {
	vec2 at = q / near_scale;
	float threshold = dither(q);
	float lit = turned_away ? 0.0 : min(light_at(at, depth), 1.0 - caster_cover(at, depth, threshold));
	color *= mix(shade_tint, light_tint, stepped(lit, 3.0, threshold));
	float air = air_light(view_center, q - view_center * near_scale, depth);
	return through_air(color, depth, stepped(air, 12.0, threshold), stepped(mist_at(at), 20.0, threshold));
}
