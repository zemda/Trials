shader_type canvas_item;
render_mode skip_vertex_transform, blend_mix;

#include "res://assets/shaders/depth/depth_view.gdshaderinc"
#include "res://assets/shaders/depth/place_light.gdshaderinc"

// red are the solid cells, green those that carry other_detail, blue is how many cells away the nearest solid one is
uniform sampler2D solid_mask : filter_nearest;
uniform vec2 grid_origin;
uniform float cell_size = 16.0;
uniform float back_scale = 0.88;
// columns run from the front edge to the back, rows are shadow, side, top and lit
uniform sampler2D palette : filter_nearest;
// alpha marks a detail pixel, red below half shades it darker and above half lighter
uniform sampler2D face_detail : filter_nearest, repeat_enable, hint_default_transparent;
uniform sampler2D other_detail : filter_nearest, repeat_enable, hint_default_transparent;
uniform float seam_every = 0.0;
uniform vec2 light_pos = vec2(1e9);
uniform float light_radius = 96.0;
uniform float light_depth = 40.0;
// faces turned to the light of the place shine by this much
uniform float place_gain = 0.0;

const int MAX_CELLS = 24;
uniform int max_cells : hint_range(1, 24) = 24;

void vertex() {
	mat4 to_world = view_to_world(SCREEN_MATRIX, CANVAS_MATRIX);
	VERTEX = (to_world * vec4(UV * 2.0 - 1.0, 0.0, 1.0)).xy;
	view_world = upright(VERTEX);
	view_center = upright((to_world * vec4(0.0, 0.0, 0.0, 1.0)).xy);
	view_scale = vec2(length(to_world[0].xy), length(to_world[1].xy));
}

// the outermost cells are free, so past them it stays free
vec3 cell_at(ivec2 cell, ivec2 last) {
	return texelFetch(solid_mask, clamp(cell, ivec2(0), last), 0).rgb;
}

void fragment() {
	vec2 o = view_offset(FRAGCOORD, SCREEN_PIXEL_SIZE);
	vec2 p = view_center + o;
	vec2 reach = o * (1.0 / back_scale - 1.0);

	vec2 pos = (p - grid_origin) / cell_size;
	vec2 dir = reach / cell_size;
	ivec2 cell = ivec2(floor(pos));
	ivec2 last = textureSize(solid_mask, 0) - 1;
	float nearest = round(cell_at(cell, last).b * 255.0);
	vec2 away = abs(floor(pos + dir * 1.01) - vec2(cell));
	if (nearest == 0.0 || nearest > max(away.x, away.y)) {
		discard;
	}

	ivec2 stride = ivec2(sign(dir));
	vec2 delta = vec2(dir.x != 0.0 ? abs(1.0 / dir.x) : 1e9, dir.y != 0.0 ? abs(1.0 / dir.y) : 1e9);
	vec2 next = vec2(
		dir.x > 0.0 ? (floor(pos.x) + 1.0 - pos.x) * delta.x : (pos.x - floor(pos.x)) * delta.x,
		dir.y > 0.0 ? (floor(pos.y) + 1.0 - pos.y) * delta.y : (pos.y - floor(pos.y)) * delta.y);

	bool hit = false;
	float t = 0.0;
	int axis = 0;
	for (int i = 0; i < MAX_CELLS && i < max_cells; i++) {
		if (next.x < next.y) {
			t = next.x;
			next.x += delta.x;
			cell.x += stride.x;
			axis = 0;
		} else {
			t = next.y;
			next.y += delta.y;
			cell.y += stride.y;
			axis = 1;
		}
		if (t > 1.0) {
			break;
		}
		if (cell_at(cell, last).r > 0.5) {
			hit = true;
			break;
		}
	}
	if (!hit) {
		discard;
	}

	vec2 q = p + reach * t;
	int row = 1;
	vec2 normal = vec2(-float(stride.x), 0.0);
	float along = q.y;
	if (axis == 1) {
		row = stride.y > 0 ? 2 : 0;
		normal = vec2(0.0, -float(stride.y));
		along = q.x;
	}

	ivec2 ramp = textureSize(palette, 0);
	bool other = texelFetch(solid_mask, cell, 0).g > 0.5;
	vec2 detail_size = vec2(other ? textureSize(other_detail, 0) : textureSize(face_detail, 0));
	ivec2 spot_on_face = ivec2(mod(vec2(floor(along), floor(t * detail_size.y)), detail_size));
	vec4 detail = other ? texelFetch(other_detail, spot_on_face, 0) : texelFetch(face_detail, spot_on_face, 0);
	int band = clamp(int(t * float(ramp.x)), 0, ramp.x - 1);

	vec3 to_light = vec3(light_pos - q, -t * light_depth);
	float near = 1.0 - smoothstep(0.0, light_radius, length(to_light));
	float facing = max(dot(normalize(to_light), vec3(normal, 0.0)), 0.0);
	float lit = near * (0.35 + 0.65 * facing);
	if (lit > 0.55) {
		row = 3;
	} else if (lit > 0.2) {
		row = min(row + 1, 3);
	}

	if (detail.a > 0.5) {
		row = clamp(row + (detail.r > 0.5 ? 1 : -1), 0, 3);
	}

	if (seam_every > 0.0 && t > 0.06) {
		float seam = mod(along - grid_origin.x * float(axis) - grid_origin.y * float(1 - axis), seam_every * cell_size);
		if (seam < 1.0) {
			row = max(row - 1, 0);
		}
	}

	vec3 color = texelFetch(palette, ivec2(band, min(row, ramp.y - 1)), 0).rgb;
	if (place_gain > 0.0 && dot(normal, light_slope) < 0.0) {
		// q lies right on the edge of a block, half a px out of it rounding cannot tip over
		vec2 spot = floor(q + 0.5 * normal) + 0.5;
		float reached = light_at(spot + normal, t * front_depth);
		color += light_tint * daylight * place_gain * stepped(reached, 3.0, dither(spot)) * (detail.a > 0.5 ? detail.r : 0.7);
	}
	COLOR = vec4(color, 1.0);
}
