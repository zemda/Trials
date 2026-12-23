shader_type canvas_item;
render_mode skip_vertex_transform, blend_mix;

#include "res://assets/shaders/depth/depth_view.gdshaderinc"
#include "res://assets/shaders/depth/drawing.gdshaderinc"

// from the nearest to the farthest
uniform sampler2D structure_0 : filter_nearest, hint_default_transparent;
uniform sampler2D structure_1 : filter_nearest, hint_default_transparent;
uniform sampler2D structure_2 : filter_nearest, hint_default_transparent;
uniform vec4 lay_0;
uniform vec4 lay_1;
uniform vec4 lay_2;
uniform vec4 tones_0[64] : source_color;
uniform vec4 tones_1[64] : source_color;
uniform vec4 tones_2[64] : source_color;
uniform int count = 0;
uniform float scales[3];
// stands only once sideways too
uniform bool alone[3];
// the light and the haze every sheet stands in
uniform vec3 lights[3];
uniform vec3 hazes[3];
uniform float dim = 1.0;
// what a closed picture shows where every sheet is open
uniform bool closed = false;
uniform vec3 beyond;
uniform vec3 daylight = vec3(1.0);
uniform vec4 region = vec4(-1e6, -1e6, 1e6, 1e6);

#define TONED(paint, lay, tones) if (lay.w > 1.5) { paint = tones[int(paint.r * 255.0 + 0.5)]; }

void vertex() {
	mat4 to_world = view_to_world(SCREEN_MATRIX, CANVAS_MATRIX);
	view_world = (to_world * vec4(UV * 2.0 - 1.0, 0.0, 1.0)).xy;
	view_center = (to_world * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	view_scale = vec2(length(to_world[0].xy), length(to_world[1].xy));
	VERTEX = view_world;
}

// the texel of a sheet behind the pixel, it moves by whole pixels of the screen
vec2 texel(float scale, vec2 o, vec2 pixel) {
	return floor(floor(view_center * scale / pixel + 0.5) * pixel + o + 0.01) + 0.5;
}

vec4 painted(sampler2D drawing, vec4 lay, vec2 q, bool once) {
	return once && (q.x < lay.x || q.x > lay.x + float(textureSize(drawing, 0).x)) ? vec4(0.0) : drawn(drawing, lay, q);
}

void fragment() {
	vec2 o = view_offset(FRAGCOORD, SCREEN_PIXEL_SIZE);
	vec2 p = view_center + o;
	if (any(lessThan(p, region.xy)) || any(greaterThan(p, region.zw))) {
		discard;
	}
	vec2 pixel = view_scale * 2.0 * SCREEN_PIXEL_SIZE;
	int sheet = 0;
	vec4 paint = painted(structure_0, lay_0, texel(scales[0], o, pixel), alone[0]);
	TONED(paint, lay_0, tones_0)
	if (paint.a < 0.5 && count > 1) {
		sheet = 1;
		paint = painted(structure_1, lay_1, texel(scales[1], o, pixel), alone[1]);
		TONED(paint, lay_1, tones_1)
	}
	if (paint.a < 0.5 && count > 2) {
		sheet = 2;
		paint = painted(structure_2, lay_2, texel(scales[2], o, pixel), alone[2]);
		TONED(paint, lay_2, tones_2)
	}
	if (paint.a < 0.5 && !closed) {
		discard;
	}
	// alpha below 0.9 shines by itself
	vec3 color = paint.a < 0.9 ? paint.rgb : paint.rgb * lights[sheet] + hazes[sheet];
	COLOR = vec4((paint.a < 0.5 ? beyond : color) * daylight * dim, 1.0);
}
