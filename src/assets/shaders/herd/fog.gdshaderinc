uniform sampler2D fog_ramp : source_color, filter_linear, repeat_disable;
uniform sampler2D fog_noise : filter_linear, repeat_enable;
const float RAMP_REACH = 260.0;
const float SCUD = 20.0;
const float EYE = 600.0;
uniform float thick = 300.0;
uniform float hour = 0.5;
uniform float land = 0.0;
uniform float gale = 0.0;
uniform float scud = 0.0;
uniform float opened = 0.0;
uniform vec4 lamps[2];
uniform vec3 lamp_colors[2];

varying vec2 world;
varying flat vec2 view_center;

vec2 center_of_view(mat4 screen_matrix, mat4 canvas_matrix) {
	return (inverse(screen_matrix * canvas_matrix) * vec4(0.0, 0.0, 0.0, 1.0)).xy;
}

float grain(vec2 at) {
	return fract(52.9829189 * fract(dot(floor(at), vec2(0.06711056, 0.00583715))));
}

vec3 lamp_light() {
	vec3 light = vec3(1.0);
	for (int i = 0; i < 2; i++) {
		float size = EYE / (EYE + lamps[i].z);
		vec2 away = (world - view_center - (lamps[i].xy - view_center) * size) / (lamps[i].w * size + 0.001);
		float near = max(1.0 - dot(away, away), 0.0);
		light += lamp_colors[i] * near * near;
	}
	return light;
}

vec3 fog_at(float up, float noise) {
	return texture(fog_ramp, vec2(clamp(0.5 - (up + noise) / (2.0 * RAMP_REACH), 0.0, 1.0), hour)).rgb * lamp_light();
}

float shreds(vec2 at, float time) {
	float slow = texture(fog_noise, at * vec2(0.0011, 0.0034) + vec2(time * 0.006, time * 0.0015)).r;
	float fast = texture(fog_noise, at * vec2(0.0031, 0.0083) + vec2(time * 0.017, -time * 0.004)).r;
	return (slow * 0.65 + fast * 0.35) * 2.0 - 1.0;
}

float scud_at(vec2 at, float time) {
	float torn = shreds(vec2(at.x + (view_center.x + land) * 0.05 + time * gale * 2.4, at.y * 2.3 + 90.0), time * 0.6);
	return scud * smoothstep(-0.06, 0.36, torn) * smoothstep(20.0, 90.0, at.y);
}

vec3 water_at(vec2 at, float line, float time, float dots) {
	float size = clamp(at.y / line, 0.05, 1.6);
	vec2 there = vec2(view_center.x + land + at.x / size, EYE * (1.0 / size - 1.0));
	float gone = 1.0 - exp(-max(there.y, 0.0) / (thick * 1.15));
	float noise = shreds(vec2(there.x, there.y * 0.9), time * 0.7);
	vec3 mirror = fog_at(-at.y * 0.9 + 26.0, 0.0) * 0.62;
	float wave = texture(fog_noise, vec2(there.x * 0.0042, there.y * 0.021 + time * 0.035)).r + texture(fog_noise, vec2(there.x * 0.0105 - time * 0.02, there.y * 0.046)).r;
	mirror *= 0.86 + 0.42 * smoothstep(1.02, 1.24, wave);
	return mix(mirror, fog_at(at.y, noise * 20.0), clamp(gone + noise * 0.16 * (1.0 - gone) + (dots - 0.5) * 0.05, 0.0, 1.0));
}
