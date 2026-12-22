#include "res://assets/shaders/depth/place_light.gdshaderinc"

// a plane is drawn in its own texels, one texel is one world pixel on screen
uniform float near_scale = 0.8;
uniform vec2 view_center;
// the sides of a sheet have this alpha and throw no shadow, they look different from everywhere
const float SIDE = 0.75;

// a drawing on a sheet, lay is its corner, the px every storey of it is moved on by so nothing comes twice in the same place,
// and 1 when it comes again above and below plus 2 when its red only names a tone
vec4 drawn(sampler2D drawing, vec4 lay, vec2 q) {
	vec2 at = floor(q - lay.xy);
	vec2 size = vec2(textureSize(drawing, 0));
	float storey = floor(at.y / size.y);
	at.x += storey * lay.z;
	return storey != 0.0 && mod(lay.w, 2.0) < 0.5 ? vec4(0.0) : texelFetch(drawing, ivec2(mod(at, size)), 0);
}

bool solid(sampler2D drawing, vec4 lay, vec2 q) {
	vec4 paint = drawn(drawing, lay, q);
	return lay.w > 1.5 ? paint.r > 0.0 : paint.a > 0.5;
}

#ifdef NOTHING_IN_FRONT
float caster_cover(vec2 at, float depth, float threshold) {
	return 0.0;
}
#else
// the two planes in front as they look this frame, they shadow this one
uniform sampler2D caster_0 : filter_linear, repeat_disable, hint_default_transparent;
uniform sampler2D caster_1 : filter_linear, repeat_disable, hint_default_transparent;
uniform vec2 caster_base_0;
uniform vec2 caster_base_1;
uniform float caster_scale_0 = 1.0;
uniform float caster_scale_1 = 1.0;
// their drawings, for what lies outside of the view
uniform sampler2D drawing_0 : filter_nearest, hint_default_transparent;
uniform sampler2D drawing_1 : filter_nearest, hint_default_transparent;
uniform vec4 lay_0;
uniform vec4 lay_1;

float sheet_cover(sampler2D caster, vec2 base, float scale, sampler2D drawing, vec4 lay, vec2 at, float depth, float threshold) {
	if (scale >= 1.0) {
		return 0.0;
	}
	float gap = depth - depth_of(scale);
	vec2 q = (at - light_slope * gap) * scale;
	vec4 blur = spread(gap, threshold);
	float seen = inside(caster, q - base);
	float cover = 0.0;
	if (seen > 0.0) {
		cover = seen * dot(clamp((alphas(caster, q - base, blur) - SIDE) / (1.0 - SIDE), 0.0, 1.0), vec4(0.25));
	}
	if (seen < 1.0) {
		vec4 there = vec4(bvec4(solid(drawing, lay, q + blur.xy), solid(drawing, lay, q - blur.xy), solid(drawing, lay, q + blur.zw), solid(drawing, lay, q - blur.zw)));
		cover = max(cover, dot(there, vec4(0.25)));
	}
	return cover;
}

float caster_cover(vec2 at, float depth, float threshold) {
	return max(sheet_cover(caster_0, caster_base_0, caster_scale_0, drawing_0, lay_0, at, depth, threshold),
		sheet_cover(caster_1, caster_base_1, caster_scale_1, drawing_1, lay_1, at, depth, threshold));
}
#endif

// what a colour of the plane looks like in this place, lit and seen through the air in front of it
vec3 placed(vec3 color, vec2 q, float depth, bool turned_away) {
	vec2 at = q / near_scale;
	float threshold = dither(q);
	float lit = turned_away ? 0.0 : min(light_at(at, depth), 1.0 - caster_cover(at, depth, threshold));
	color *= mix(shade_tint, light_tint * daylight, stepped(lit, 3.0, threshold));
	float air = air_light(view_center, q - view_center * near_scale, depth);
	return through_air(color, depth, stepped(air, 12.0, threshold), stepped(mist_at(at), 20.0, threshold));
}
