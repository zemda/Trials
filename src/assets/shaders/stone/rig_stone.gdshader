shader_type canvas_item;

// Him as stone, in the light of stone.gdshader. His figure is flat, so the way a pixel faces comes from its outline.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D grain : repeat_enable, filter_nearest;
uniform vec3 marble : source_color = vec3(0.86, 0.80, 0.68);
uniform vec3 star : source_color = vec3(0.34, 0.58, 0.62);
uniform vec3 night : source_color = vec3(0.030, 0.052, 0.066);
// px over which its edges are round
uniform float round_off = 3.0;
uniform float front = 64.0;
uniform float reach = 320.0;
// 1 in his look, 0 behind his back
instance uniform float look = 1.0;
instance uniform vec2 eyes;
// world y above which it is not stone yet
instance uniform float rim = -1000000.0;
instance uniform vec2 pivot;

const float CELL = 1.05;
const float TONES = 14.0;

varying vec2 world_pos;
varying flat vec2 per_px;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	mat4 to_clip = SCREEN_MATRIX * CANVAS_MATRIX;
	per_px = vec2(length(to_clip[0].xy), length(to_clip[1].xy)) * 0.5;
}

float solid(vec2 at) {
	return step(0.5, textureLod(screen_texture, at, 0.0).a);
}

void fragment() {
	vec4 raw = textureLod(screen_texture, SCREEN_UV, 0.0);
	vec2 cell = floor((world_pos - pivot) / CELL);
	float rough = textureLod(grain, cell / vec2(textureSize(grain, 0)), 0.0).r;
	if (raw.a < 0.5 || world_pos.y < rim + (rough - 0.5) * 9.0) {
		discard;
	}
	vec2 side = vec2(0.0);
	for (float i = 1.0; i <= 3.0; i++) {
		vec2 off = per_px * round_off * i / 3.0;
		side.x += solid(SCREEN_UV - vec2(off.x, 0.0)) - solid(SCREEN_UV + vec2(off.x, 0.0));
		side.y += solid(SCREEN_UV - vec2(0.0, off.y)) - solid(SCREEN_UV + vec2(0.0, off.y));
	}
	side /= 3.4;
	side /= max(length(side), 1.0);
	vec3 n = vec3(side, sqrt(max(1.0 - dot(side, side), 0.0)));
	float own = mix(0.62, 1.0, raw.r / raw.a) * (0.72 + 0.56 * rough);
	vec3 to_eyes = vec3(eyes - world_pos, front);
	float far = length(to_eyes);
	float rim_light = pow(1.0 - n.z, 1.5) * max(dot(n.xy, vec2(-0.62, -0.78)), 0.0);
	float seen = own * (0.42 + 0.35 * rim_light + 0.75 * max(dot(n, to_eyes / far), 0.0) / (1.0 + far * far / (reach * reach)));
	float starlit = own * (0.10 + 0.14 * max(dot(n, vec3(-0.5, -0.7, 0.3)), 0.0) + 0.75 * rim_light);
	vec3 warm = night * 0.8 + floor(seen * TONES + 0.5) / TONES * marble;
	vec3 cold = night + floor(starlit * TONES + 0.5) / TONES * star;
	COLOR = vec4(mix(cold, warm, look), 1.0);
}
