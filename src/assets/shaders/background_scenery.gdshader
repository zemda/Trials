shader_type canvas_item;
render_mode skip_vertex_transform, blend_mix;

#include "res://assets/shaders/upright.gdshaderinc"

uniform sampler2D wall_tex : filter_nearest, repeat_enable;
uniform sampler2D far_tex : filter_nearest, repeat_enable;
uniform sampler2D near_tex : filter_nearest, repeat_enable;
uniform sampler2D mouth_tex : filter_nearest, repeat_enable;

uniform float scenery_time = 0.0;
uniform float pattern_shift = 0.0;
uniform bool cave_outside = false;
uniform int zone_count = 0;
uniform vec4 zones[4];
uniform vec2 layers[3];
uniform int bound_count = 0;
uniform vec4 bounds[4];

uniform vec3 wall_haze : source_color = vec3(0.12, 0.11, 0.21);
uniform vec3 wall_light : source_color = vec3(0.02, 0.026, 0.05);
uniform vec3 wall_rim : source_color = vec3(0.2, 0.21, 0.4);
uniform vec3 far_rim : source_color = vec3(0.13, 0.13, 0.27);
uniform vec3 near_rim : source_color = vec3(0.08, 0.08, 0.17);
uniform vec3 glow_worm : source_color = vec3(0.05, 0.09, 0.12);
uniform vec3 dust_color : source_color = vec3(0.16, 0.17, 0.24);
uniform float dust_fall = 9.0;
uniform vec3 shaft_color : source_color = vec3(0.05, 0.065, 0.1);

const float DUST_RATE = 0.9;

varying vec2 world;
varying flat vec2 cam;
varying flat vec2 ndc_scale;

void vertex() {
	mat4 to_world = inverse(SCREEN_MATRIX * CANVAS_MATRIX);
	VERTEX = (to_world * vec4(UV * 2.0 - 1.0, 0.0, 1.0)).xy;
	world = upright(VERTEX);
	cam = upright((to_world * vec4(0.0, 0.0, 0.0, 1.0)).xy);
	ndc_scale = vec2(length(to_world[0].xy), length(to_world[1].xy));
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec4 fetch(sampler2D tex, vec2 q) {
	ivec2 size = textureSize(tex, 0);
	return texelFetch(tex, ivec2(mod(floor(q), vec2(size))), 0);
}

vec2 cave_depth(vec2 q, float rate, float grow) {
	float inside = -1e7;
	float along = q.x;
	for (int i = 0; i < 4; i++) {
		if (i >= zone_count) {
			break;
		}
		vec4 z = round(zones[i] * rate);
		float across = min(q.x - z.x, z.z - q.x);
		float down = min(q.y - z.y, z.w - q.y);
		float m = min(across, down);
		if (m > inside) {
			inside = m;
			along = down <= across ? q.x : q.y;
		}
	}
	float depth = cave_outside ? -inside : inside;
	return vec2(depth + grow, along);
}

float mouth(float depth, float along) {
	float height = float(textureSize(mouth_tex, 0).y);
	if (depth >= height) {
		return 1.0;
	}
	if (depth < 0.0) {
		return 0.0;
	}
	return fetch(mouth_tex, vec2(along, depth)).a;
}

bool within_bounds(vec2 p) {
	for (int i = 0; i < bound_count; i++) {
		if (all(greaterThanEqual(p, bounds[i].xy)) && all(lessThan(p, bounds[i].zw))) {
			return true;
		}
	}
	return bound_count == 0;
}

vec2 layer(vec2 o, float rate, vec2 step_size) {
	return o + floor(cam * rate / step_size + 0.5) * step_size;
}

void fragment() {
	if (!within_bounds(world)) {
		discard;
	}
	float t = scenery_time;
	vec2 wpf = ndc_scale * 2.0 * SCREEN_PIXEL_SIZE;
	vec2 dir = sign(vec2(dFdx(world.x), dFdy(world.y)));
	vec2 signed_step = wpf * dir;
	vec2 centre = round((FRAGCOORD.xy - (world - cam) / signed_step) * 2.0) * 0.5;
	vec2 o = (FRAGCOORD.xy - centre) * signed_step;

	vec3 premul = vec3(0.0);
	float alpha = 0.0;

	vec2 qw = layer(o, layers[0].x, wpf);
	vec2 tw = qw + vec2(pattern_shift, 0.0);
	vec2 dw = cave_depth(qw, layers[0].x, layers[0].y) + vec2(0.0, pattern_shift);
	float wall_cover = mouth(dw.x, dw.y);
	if (wall_cover > 0.0) {
		vec3 wall = fetch(wall_tex, tw).rgb;
		float spark = max(wall.b - wall.r, 0.0) * step(0.4, wall.b);
		float pulse = 0.65 + 0.35 * sin(t * (0.7 + hash(floor(tw / 24.0)) * 1.3) + hash(floor(tw / 24.0) + 3.1) * 6.28);
		wall = mix(wall, wall_haze, 0.22 + 0.3 * spark);
		wall += wall * spark * 0.6 * pulse;
		float lit = exp(-max(dw.x - 160.0, 0.0) / 260.0);
		float rim = wall_cover * (1.0 - mouth(dw.x - 1.0, dw.y - 1.0));
		wall += wall_light * lit;
		wall += wall_rim * rim * (0.35 + 0.65 * lit);

		vec2 cell = floor(tw / vec2(40.0, 52.0));
		float worm = hash(cell + 17.0);
		if (worm > 0.86) {
			vec2 spot = cell * vec2(40.0, 52.0) + floor(vec2(hash(cell + 2.0), hash(cell + 5.0)) * vec2(36.0, 44.0)) + 2.0;
			vec2 d = floor(tw) - spot;
			float glow = 0.5 + 0.5 * sin(t * (0.5 + worm) + worm * 40.0);
			if (d.x == 0.0 && d.y <= 0.0 && d.y > -4.0 - floor(worm * 30.0)) {
				wall += glow_worm * (d.y == 0.0 ? 4.0 * glow : 0.4);
			}
		}
		premul = wall * wall_cover;
		alpha = wall_cover;
	}

	vec2 qf = layer(o, layers[1].x, wpf);
	float sf = pattern_shift * 1.7 + 311.0;
	vec2 tf = qf + vec2(sf, 0.0);
	vec2 df = cave_depth(qf, layers[1].x, layers[1].y) + vec2(0.0, sf);
	vec4 far_texel = fetch(far_tex, tf);
	float far_cover = far_texel.a * mouth(df.x, df.y + 517.0);
	if (far_cover > 0.0) {
		vec3 far = far_texel.rgb;
		float lit = exp(-max(df.x - 160.0, 0.0) / 300.0);
		float edge = 1.0 - fetch(far_tex, tf - 1.0).a * mouth(df.x - 1.0, df.y + 516.0);
		far += far_rim * edge * (0.45 + 0.55 * lit);
		premul = mix(premul, far, far_cover);
		alpha = mix(alpha, 1.0, far_cover);
	}

	vec2 qn = layer(o, layers[2].x, wpf);
	float sn = pattern_shift * 2.3 + 977.0;
	vec2 tn = qn + vec2(sn, 0.0);
	vec2 dn = cave_depth(qn, layers[2].x, layers[2].y) + vec2(0.0, sn);
	vec4 near_texel = fetch(near_tex, tn);
	float near_cover = near_texel.a * mouth(dn.x, dn.y + 1031.0);
	if (near_cover > 0.0) {
		vec3 near = near_texel.rgb;
		float lit = exp(-max(dn.x - 160.0, 0.0) / 300.0);
		float edge = 1.0 - fetch(near_tex, tn - 1.0).a * mouth(dn.x - 1.0, dn.y + 1030.0);
		near += near_rim * edge * (0.4 + 0.6 * lit);
		premul = mix(premul, near, near_cover);
		alpha = mix(alpha, 1.0, near_cover);
	}

	vec2 qd = layer(o, DUST_RATE, wpf);
	vec2 dd = cave_depth(qd, DUST_RATE, 0.0);
	if (dd.x > 0.0 && alpha > 0.0) {
		vec2 drift = qd + vec2(0.0, -t * dust_fall);
		vec2 cell = floor(drift / 56.0);
		float h = hash(cell + 41.0);
		if (h > 0.45) {
			vec2 spot = cell * 56.0 + 8.0 + floor(vec2(hash(cell + 7.0), hash(cell + 9.0)) * 40.0);
			spot.x += floor(sin(t * (0.4 + h) + h * 30.0) * 3.0 + 0.5);
			if (all(equal(floor(drift), spot))) {
				float fade = smoothstep(0.0, 200.0, dd.x);
				premul += dust_color * (0.5 + 0.5 * sin(t * 1.7 + h * 50.0)) * fade * alpha;
			}
		}
	}

	vec2 beam_depth = cave_depth(qf, layers[1].x, 0.0);
	if (beam_depth.x > 0.0 && alpha > 0.0) {
		float lean = tf.x + qf.y * 0.42;
		float band = sin(lean / 70.0 + sin(t * 0.11) * 0.8) * 0.5 + sin(lean / 29.0 - t * 0.07) * 0.5;
		float shaft = smoothstep(0.35, 0.95, band) * exp(-beam_depth.x / 320.0) * smoothstep(0.0, 120.0, beam_depth.x);
		premul += shaft_color * shaft * alpha;
	}

	COLOR = alpha > 0.0 ? vec4(premul / alpha, alpha) : vec4(0.0);
}
