#include "res://assets/shaders/upright.gdshaderinc"
varying vec2 view_world;
varying flat vec2 view_center;
varying flat vec2 view_scale;

mat4 view_to_world(mat4 screen_matrix, mat4 canvas_matrix) {
	return inverse(screen_matrix * canvas_matrix);
}

// world offset of this fragment from the view centre, exact even far from the origin
vec2 view_offset(vec4 frag_coord, vec2 screen_pixel_size) {
	vec2 per_fragment = view_scale * 2.0 * screen_pixel_size;
	vec2 dir = sign(vec2(dFdx(view_world.x), dFdy(view_world.y)));
	vec2 signed_step = per_fragment * dir;
	vec2 centre = round((frag_coord.xy - (view_world - view_center) / signed_step) * 2.0) * 0.5;
	return (frag_coord.xy - centre) * signed_step;
}

vec2 world_pixel(vec2 world) {
	return floor(world) + 0.5;
}
