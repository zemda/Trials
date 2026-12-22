shader_type canvas_item;
render_mode skip_vertex_transform, blend_mix;

#include "res://assets/shaders/upright.gdshaderinc"

uniform sampler2D layer_0 : filter_nearest;
uniform sampler2D layer_1 : filter_nearest;
uniform sampler2D layer_2 : filter_nearest;
uniform sampler2D layer_3 : filter_nearest;
uniform sampler2D layer_4 : filter_nearest;
uniform sampler2D layer_5 : filter_nearest;
uniform sampler2D layer_6 : filter_nearest;
uniform sampler2D layer_7 : filter_nearest;
uniform int layer_count = 0;
uniform vec2 rates[8];
uniform vec2 offsets[8];
uniform float drifts[8];
uniform float repeats[8];
uniform int loop_rows[8];
uniform float flash_light[8];
uniform float now = 0.0;
uniform float backdrop_height = 0.0;

uniform vec4 rain : source_color = vec4(0.0);
uniform vec4 lightning : source_color = vec4(0.0);

const float RAIN_RATE = 0.3;
const float FLASH_SLOT = 6.0;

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

vec2 scrolled(vec2 o, vec2 rate, vec2 step_size) {
	return o + floor((cam - vec2(0.0, backdrop_height)) * rate / step_size + 0.5) * step_size;
}

vec4 silhouette(sampler2D tex, int i, vec2 o, vec2 step_size) {
	vec2 q = scrolled(o, rates[i], step_size) - offsets[i];
	q.x -= floor(now * drifts[i]);
	ivec2 size = textureSize(tex, 0);
	ivec2 p = ivec2(floor(q));
	if (repeats[i] > 0.5) {
		p.x -= size.x * int(floor(float(p.x) / float(size.x)));
	} else if (p.x < 0 || p.x >= size.x) {
		return vec4(0.0);
	}
	p.y = min(p.y, size.y - 1);
	if (p.y < 0) {
		p.y -= loop_rows[i] * int(floor(float(p.y) / float(loop_rows[i])));
	}
	vec4 c = texelFetch(tex, p, 0);
	return vec4(c.rgb * c.a, c.a);
}

vec4 over(vec4 back, vec4 front) {
	return front + back * (1.0 - front.a);
}

// what is behind a layer that already covers the pixel is never looked up
vec4 behind(vec4 front, sampler2D tex, int i, vec2 o, vec2 step_size, float flash) {
	if (i >= layer_count || front.a >= 1.0) {
		return front;
	}
	vec4 c = silhouette(tex, i, o, step_size);
	c.rgb += lightning.rgb * flash * c.a * flash_light[i];
	return over(c, front);
}

float rain_streak(vec2 o, vec2 step_size) {
	vec2 q = floor(scrolled(o, vec2(RAIN_RATE), step_size));
	q.x += floor(q.y * 0.3);
	float column = floor(q.x / 5.0);
	float h = hash(vec2(column, 3.1));
	if (h < 0.35 || q.x != column * 5.0 + floor(h * 4.0)) {
		return 0.0;
	}
	float period = 60.0 + floor(h * 90.0);
	float fall = q.y - floor(now * (150.0 + h * 60.0)) + floor(h * 997.0);
	return step(mod(fall, period), 5.0 + floor(h * 4.0)) * (0.45 + 0.55 * h);
}

float flash_at(out vec2 spot) {
	float slot = floor(now / FLASH_SLOT);
	float h = hash(vec2(slot, 7.7));
	float since = now - (slot + h * 0.6) * FLASH_SLOT;
	spot = vec2((hash(vec2(slot, 1.3)) - 0.5) * 420.0, -170.0 + hash(vec2(slot, 2.9)) * 60.0);
	if (h < 0.45 || since < 0.0) {
		return 0.0;
	}
	float second = step(0.16, since) * exp(-(since - 0.16) * 6.0) * 0.8;
	return max(exp(-since * 9.0), second);
}

void fragment() {
	vec2 wpf = ndc_scale * 2.0 * SCREEN_PIXEL_SIZE;
	vec2 dir = sign(vec2(dFdx(world.x), dFdy(world.y)));
	vec2 signed_step = wpf * dir;
	vec2 centre = round((FRAGCOORD.xy - (world - cam) / signed_step) * 2.0) * 0.5;
	vec2 o = (FRAGCOORD.xy - centre) * signed_step;

	float flash = 0.0;
	vec4 glow = vec4(0.0);
	if (lightning.a > 0.0) {
		vec2 spot;
		flash = flash_at(spot) * lightning.a;
		float bright = flash * exp(-length((floor(o) - spot) * vec2(0.6, 1.0)) / 150.0) * 0.5;
		glow = vec4(lightning.rgb * bright, bright);
	}
	vec4 acc = vec4(0.0);
	acc = behind(acc, layer_7, 7, o, wpf, flash);
	acc = behind(acc, layer_6, 6, o, wpf, flash);
	acc = behind(acc, layer_5, 5, o, wpf, flash);
	acc = behind(acc, layer_4, 4, o, wpf, flash);
	acc = behind(acc, layer_3, 3, o, wpf, flash);
	acc = behind(acc, layer_2, 2, o, wpf, flash);
	acc = behind(acc, layer_1, 1, o, wpf, flash);
	acc = behind(acc, layer_0, 0, o, wpf, flash);
	if (rain.a > 0.0 && acc.a < 1.0) {
		float drop = rain_streak(o, wpf) * rain.a;
		acc = over(vec4(rain.rgb * drop, drop), acc);
	}
	acc = over(glow, acc);

	COLOR = acc.a > 0.0 ? vec4(acc.rgb / acc.a, acc.a) : vec4(0.0);
}
