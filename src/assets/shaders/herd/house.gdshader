shader_type canvas_item;
render_mode skip_vertex_transform;

#include "res://assets/shaders/herd/fog.gdshaderinc"
#include "res://assets/shaders/herd/lake.gdshaderinc"
#include "res://assets/shaders/herd/window_light.gdshaderinc"
#include "res://assets/shaders/herd/street.gdshaderinc"
#include "res://assets/shaders/herd/in_front.gdshaderinc"

instance uniform float depth = 0.0;
instance uniform float dark = 0.0;
instance uniform float waterline = 0.0;
instance uniform float rises = 0.0;
instance uniform vec3 passes = vec3(0.0);
uniform float mirrors = 1.0;
uniform float breaks = 0.0;

uniform vec3 edge_color : source_color = vec3(0.78, 0.86, 0.84);

varying flat vec4 part;
const vec3 BEFORE = vec3(0.012, 0.02, 0.024);
const float BEFORE_ALPHA = 0.4;
const float NEARER = -100.0;
const float SHADED = 0.6;
const float OUTLINE = 1.6;
const float RESTING = 0.5;
const float CALLED = 0.5;
const vec3 ASLEEP = vec3(0.56, 0.5, 0.39);
const float FAR = 6000.0;
const float STREET_ENDS = 330.0;
const vec2 PASS = vec2(14.0, 23.0);

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	view_center = center_of_view(SCREEN_MATRIX, CANVAS_MATRIX);
	part = COLOR;
	VERTEX = world;
}

void fragment() {
	float size = EYE / (EYE + depth);
	vec2 there = view_center + (world - view_center) / size;
	float under = max(world.y - waterline, 0.0);
	vec2 uv = UV;
	float through = step(1.5, part.g);
	if (part.g > 0.5) {
		float line = floor(under / size * 0.5);
		float sway = texture(fog_noise, vec2(line * 0.31 + TIME * 0.05, line * 0.117 - TIME * 0.11)).r * 2.0 - 1.0;
		uv += dFdx(UV) / dFdx(world.x) * sway * min(under * 0.14, 7.0) * mix(1.0, 0.4, through);
	}
	vec2 beside = dFdx(UV) / dFdx(world.x);
	vec2 below = dFdy(UV) / dFdy(world.y);
	vec4 paint = texture(TEXTURE, uv);
	if (paint.a < 0.02 || (part.g > 0.5 && world.y < waterline) || (rises > 0.5 && world.y > waterline)) {
		discard;
	}
	if (part.b > 0.5) {
		paint.rgb = edge_color;
	}
	float noise = shreds(there + vec2(land, 0.0), TIME);
	float up = view_center.y - world.y;
	float gone = 1.0 - exp(-max(depth, 0.0) / thick);
	float low = smoothstep(90.0 * size, 0.0, abs(waterline - world.y)) * 0.42;
	float veil = clamp(gone + (low + noise * 0.42) * (0.25 + gone) * (1.0 - gone * 0.6) + noise * gone * (1.0 - gone) * 1.5, 0.0, 1.0);
	veil = floor(veil * 30.0 + grain(world)) / 30.0;
	vec3 fog = fog_at(up, noise * 14.0);
	if (part.g > 0.5) {
		fog = water_at(vec2(world.x - view_center.x, up), (view_center.y - waterline) / size, TIME, 0.5);
		veil = mix(veil, 1.0, mix(0.35, 0.12, through));
	}
	vec3 color = mix(paint.rgb, dot(paint.rgb, vec3(0.3, 0.6, 0.1)) * ASLEEP, dark);
	float alpha = paint.a * part.a;
	if (part.r > 0.5) {
		float flare = part.r - 1.0;
		color *= 1.0 + flare * 0.9;
		alpha *= paint.a < 0.9 ? 1.0 + flare * 1.4 : 1.0;
		color = mix(color, fog + color * 0.55, veil * 0.62);
	} else {
		if (shine > 0.0 && part.g < 0.5) {
			color += color * window_color * window_light(world) * shine * LIT * smoothstep(lit_from, lit_from + 90.0, depth) * smoothstep(0.0, 70.0 * size, waterline - world.y);
		}
		if (street_between.y > 0.0 && part.g < 0.5 && depth < STREET_ENDS) {
			vec4 next = texture(TEXTURE, uv + below * 2.0);
			float lip = clamp(dot(paint.rgb - next.rgb * next.a, vec3(0.34)) * 5.0, 0.0, 1.0);
			float over = (waterline - world.y) / size;
			float light = street_below(there.x, over, depth) * smoothstep(STREET_ENDS, STREET_ENDS - 100.0, depth) * (0.5 + 1.3 * street_waves(vec2(there.x, over), TIME));
			color += (paint.rgb * 2.4 + 0.012) * (0.55 + 1.5 * lip) * street_color * light;
		}
		color = mix(color, fog, veil);
	}
	if (scud > 0.0 && depth > FAR && part.g < 0.5) {
		color = mix(color, fog_at(SCUD, 0.0), scud_at(vec2(world.x - view_center.x, up), TIME));
	}
	if (lake > 0.0 && depth > 0.0) {
		float eye = (waterline - view_center.y) / size;
		float over = (waterline - world.y) / size;
		float top = lake + noise * 14.0;
		float way = part.g > 0.5 ? EYE * (eye / (world.y - view_center.y) - 1.0) : min((EYE + depth) * (top - over) / max(eye - over, 1.0), depth);
		float lost = sunk(way);
		if (part.g > 0.5) {
			alpha *= 1.0 - lost;
		} else {
			vec3 sheet = lake_at(vec2(world.x - view_center.x, up), eye - lake, TIME);
			alpha *= smoothstep(14.0, 0.0, -over);
			color = mix(color, part.r > 0.5 ? sheet + color * 0.5 * (1.0 - 0.8 * lost) : sheet, floor(lost * 30.0 + grain(world)) / 30.0);
		}
	}
	if (part.g > 0.5) {
		float waves = texture(fog_noise, vec2(there.x * 0.0061, under / size * 0.052 - TIME * 0.05)).r;
		alpha *= part.r > 0.5 ? 0.8 * smoothstep(210.0, 20.0, under) * mix(0.16, 1.0, smoothstep(0.36, 0.6, waves + 8.0 / (12.0 + under))) : 0.78 * smoothstep(170.0, 0.0, under);
		alpha *= (1.0 - gone * 0.6) * mirrors;
		alpha *= breaks > 0.0 ? smoothstep(0.2, 1.0, under / breaks) * mix(0.25, 1.0, smoothstep(0.42, 0.56, waves)) : 1.0;
		alpha = mix(alpha, paint.a * smoothstep(320.0, 0.0, under), through);
	}
	float lies = min(gone * 3.0, 1.0) * max(smoothstep(290.0, 225.0, thick), opened) * (1.0 - through);
	alpha *= mix(1.0, smoothstep(0.0, 40.0 * size, abs(waterline - world.y)), lies);
	float before = clamp(-depth / 150.0, 0.0, 1.0);
	if (before > 0.0 && depth + him.z > NEARER) {
		if (part.r > 0.5) {
			alpha *= mix(1.0, mix(RESTING, 1.0, clamp((part.r - 1.0) / CALLED, 0.0, 1.0)), before);
		} else {
			float around = min(min(texture(TEXTURE, uv + beside * OUTLINE).a, texture(TEXTURE, uv - beside * OUTLINE).a), min(texture(TEXTURE, uv + below * OUTLINE).a, texture(TEXTURE, uv - below * OUTLINE).a));
			color = mix(color, BEFORE, before * mix(1.0, SHADED, smoothstep(0.2, 0.8, around)));
		}
		COLOR = vec4(color, alpha * mix(1.0, shut_at(world, noise), before));
	} else {
		COLOR = vec4(mix(color, BEFORE, before), alpha * mix(1.0, BEFORE_ALPHA, before));
	}
	COLOR.a *= mix(1.0, smoothstep(PASS.x, PASS.y, length((world - passes.xy) * vec2(1.0, 0.62))), passes.z);
}
