shader_type canvas_item;

uniform sampler2D crest_tex : filter_nearest, repeat_enable;
uniform int crest_frames = 5;
uniform int crest_rows = 8;
uniform int swell_rows = 3;
uniform sampler2D depth_tex : filter_nearest, repeat_enable;
uniform sampler2D glint_tex : filter_nearest, repeat_enable;
uniform sampler2D bubble_tex : filter_nearest, repeat_enable;
uniform sampler2D spray_tex : filter_nearest;
uniform int spray_frames = 8;
uniform sampler2D splash_tex : filter_nearest;
uniform int splash_frames = 8;
uniform sampler2D seep_tex : filter_nearest, repeat_enable;
uniform sampler2D solid_mask : filter_nearest;
uniform vec2 mask_origin = vec2(0.0);
uniform float cell_size = 16.0;

uniform vec4 crest_color : source_color = vec4(1.0);
uniform vec4 calm_color : source_color = vec4(0.84, 0.8, 1.0, 1.0);
uniform vec4 foam_color : source_color = vec4(0.7, 0.8, 0.95, 1.0);
uniform vec4 alert_color : source_color = vec4(1.0, 0.5, 0.62, 1.0);
uniform vec4 glint_a : source_color = vec4(0.1, 0.9, 0.55, 0.32);
uniform vec4 glint_b : source_color = vec4(0.36, 0.95, 0.69, 0.32);
uniform vec4 bubble_color : source_color = vec4(0.55, 0.62, 0.9, 0.22);
uniform vec4 rock_shade : source_color = vec4(0.0, 0.0, 0.0, 0.7);
uniform float seep_alpha : hint_range(0.0, 1.0) = 0.5;
uniform float seep_reach = 24.0;
uniform float body_alpha : hint_range(0.0, 1.0) = 0.94;
uniform float edge_offset = 90.0;
uniform float spray_spacing = 40.0;

uniform float clock = 0.0;
uniform vec3 scroll = vec3(0.0);
uniform vec2 rise = vec2(0.0);
uniform float crest_frame = 0.0;
uniform float splash_frame = 0.0;
uniform float alert : hint_range(0.0, 1.0) = 0.0;
uniform float calm : hint_range(0.0, 1.0) = 0.0;
uniform float surge : hint_range(0.0, 1.0) = 0.0;
uniform float spray_chance : hint_range(0.0, 1.0) = 0.15;

varying vec2 local;
varying vec2 world;

float hash(float n) {
	return fract(sin(n * 127.1 + 311.7) * 43758.5453);
}

vec4 tiled(sampler2D tex, vec2 p) {
	vec2 size = vec2(textureSize(tex, 0));
	return texelFetch(tex, ivec2(mod(p, size)), 0);
}

bool solid_at(vec2 p) {
	ivec2 size = textureSize(solid_mask, 0);
	ivec2 cell = ivec2(floor((p - mask_origin) / cell_size));
	if (cell.x < 0 || cell.y < 0 || cell.x >= size.x || cell.y >= size.y) {
		return false;
	}
	return texelFetch(solid_mask, cell, 0).r > 0.5;
}

float seep_fade(vec2 p) {
	vec2 cell = floor((p - mask_origin) / cell_size);
	float near = seep_reach + 1.0;
	for (int dy = -2; dy <= 0; dy++) {
		for (int dx = -2; dx <= 2; dx++) {
			vec2 low = mask_origin + (cell + vec2(float(dx), float(dy))) * cell_size;
			if (!solid_at(low + 0.5 * cell_size)) {
				vec2 gap = abs(p - clamp(p, low, low + cell_size - 1.0));
				near = min(near, max(gap.x, gap.y));
			}
		}
	}
	float steps = seep_reach / 8.0;
	return clamp(1.0 - floor((near - 1.0) / 8.0) / steps, 0.0, 1.0);
}

vec4 splash(vec2 px, int row, float surface) {
	float edge = mask_origin.x + floor((px.x - mask_origin.x) / cell_size) * cell_size;
	ivec2 size = textureSize(splash_tex, 0);
	int width = size.x / splash_frames;
	int srow = row + size.y - 2;
	if (srow < 0 || srow >= size.y) {
		return vec4(0.0);
	}
	float left = px.x - edge;
	float right = edge + cell_size - 1.0 - px.x;
	float side = left < right ? -1.0 : 1.0;
	float dist = min(left, right);
	if (dist >= float(width)) {
		return vec4(0.0);
	}
	float wall_x = side < 0.0 ? edge - 1.0 : edge + cell_size;
	if (!solid_at(vec2(wall_x, surface + 0.5)) || !solid_at(vec2(wall_x, px.y + 0.5))) {
		return vec4(0.0);
	}
	float seed = hash(floor(wall_x / cell_size) * 3.7 + floor(surface / cell_size) * 1.3);
	int frame = int(mod(splash_frame + floor(seed * float(splash_frames)), float(splash_frames)));
	return texelFetch(splash_tex, ivec2(frame * width + int(dist), srow), 0);
}

vec4 spray(vec2 px, int row) {
	ivec2 size = textureSize(spray_tex, 0);
	int width = size.x / spray_frames;
	int srow = row + size.y;
	if (srow < 0) {
		return vec4(0.0);
	}
	float column = floor(px.x / spray_spacing);
	float phase = clock / 1.3 + hash(column);
	float cycle = floor(phase);
	if (hash(column * 13.1 + cycle * 7.7) >= spray_chance) {
		return vec4(0.0);
	}
	int frame = int(fract(phase) * float(spray_frames) * 2.0);
	if (frame >= spray_frames) {
		return vec4(0.0);
	}
	float x0 = column * spray_spacing + floor(hash(column * 3.3 + cycle) * (spray_spacing - float(width)));
	int sx = int(px.x - x0);
	if (sx < 0 || sx >= width) {
		return vec4(0.0);
	}
	return texelFetch(spray_tex, ivec2(frame * width + sx, srow), 0);
}

void vertex() {
	local = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float d = local.y - edge_offset;
	vec4 result = vec4(0.0);
	vec2 px = floor(world);
	float surface = world.y - d;
	int row = int(floor(d));
	bool rock = d >= -16.0 && solid_at(world);
	vec3 crest = mix(mix(crest_color.rgb, calm_color.rgb, calm), vec3(1.0), surge);
	if (d < -16.0) {
		result = vec4(0.0);
	} else if (rock) {
		result = d >= 0.0 ? rock_shade : vec4(0.0);
		float seep = row == 0 && tiled(seep_tex, vec2(px.x + scroll.x, 0.0)).a > 0.5 ? seep_fade(px + 0.5) : 0.0;
		if (seep > 0.0) {
			float a = mix(seep_alpha, 1.0, alert * alert) * seep;
			float total = a + result.a * (1.0 - a);
			result = vec4((crest * a + result.rgb * result.a * (1.0 - a)) / total, total);
		}
	} else if (d < 0.0) {
		if (!solid_at(vec2(px.x + 0.5, surface + 0.5))) {
			vec4 s = splash(px, row, surface);
			vec4 p = spray(px, row);
			result = vec4(crest, max(s.a, p.a) * (1.0 - calm));
		}
	} else {
		vec3 rgb = tiled(depth_tex, vec2(px.x, float(min(row, textureSize(depth_tex, 0).y - 1)))).rgb;
		if (row >= 6) {
			float b = max(tiled(bubble_tex, vec2(px.x, px.y + rise.x)).a, tiled(bubble_tex, vec2(px.x + 37.0, px.y + rise.y + 51.0)).a * 0.6);
			rgb = mix(rgb, bubble_color.rgb, b * bubble_color.a);
		}
		int glint_row = row - 3;
		if (glint_row >= 0 && glint_row < textureSize(glint_tex, 0).y) {
			float g = tiled(glint_tex, vec2(px.x + scroll.z, float(glint_row))).a;
			vec4 tint = mix(glint_a, glint_b, 0.5 + 0.5 * sin(px.x * 0.0045 + clock * 0.25));
			rgb = mix(rgb, tint.rgb, g * tint.a * (1.0 - 0.5 * calm));
		}
		float a = body_alpha;
		if (row < crest_rows) {
			float offset = row < swell_rows ? scroll.x : scroll.y;
			int frame = int(crest_frame);
			vec4 t = tiled(crest_tex, vec2(px.x + offset, float(frame * crest_rows + row)));
			vec4 s = splash(px, row, surface);
			if (s.a > 0.5) {
				t = s;
			}
			if (t.a > 0.5) {
				bool core = t.r > 0.9;
				vec3 foam = mix(foam_color.rgb, alert_color.rgb, alert * alert);
				foam = mix(foam, vec3(1.0), surge);
				float foam_a = mix(0.4, 1.0, max(alert, surge)) * (1.0 - 0.6 * calm);
				vec3 line = row == 0 ? mix(crest_color.rgb, vec3(1.0), surge) : crest;
				vec3 c = core ? line : foam;
				float k = core ? 1.0 : foam_a;
				rgb = mix(rgb, c, k);
				a = max(a, k);
			}
		}
		result = vec4(rgb, a);
	}
	COLOR = result;
}
