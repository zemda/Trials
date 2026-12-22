shader_type canvas_item;

#include "res://assets/shaders/upright.gdshaderinc"

uniform float time_scale : hint_range(0.1, 5.0) = 0.3;
uniform float scale_factor : hint_range(0.01, 1000.0) = 600.0;

uniform vec4 star_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float star_density : hint_range(0.0, 1.0) = 0.03;
uniform float star_twinkle_speed : hint_range(0.0, 5.0) = 3.675;

uniform vec4 aurora_color1 : source_color = vec4(0.1, 0.5, 0.8, 1.0);
uniform vec4 aurora_color2 : source_color = vec4(0.1, 0.8, 0.4, 1.0);
uniform float aurora_speed : hint_range(0.0, 5.0) = 2.0;
uniform float aurora_intensity : hint_range(0.0, 1.0) = 0.288;
uniform float aurora_frequency : hint_range(0.0, 3.0) = 0.379;

uniform vec4 milkyway_color : source_color = vec4(0.5, 0.5, 0.8, 0.2);
uniform float milkyway_intensity : hint_range(0.0, 2.0) = 1.0;
uniform float milkyway_scale_factor : hint_range(0.1, 10.0) = 1.0;
uniform int milkyway_style : hint_range(0, 1) = 0;

uniform float shooting_star_chance : hint_range(0.0, 1.0) = 1.0;
uniform float shooting_star_speed : hint_range(0.5, 10.0) = 1.31;

uniform float sky_seed = 0.0;
uniform float sky_time = -1.0;
uniform vec4 sky_rect = vec4(-808.0, -2675.0, 6392.0, 3282.0);
uniform float backdrop_height = 0.0;
uniform float parallax_strength : hint_range(0.0, 1.0) = 0.0;

uniform vec3 zenith_color : source_color = vec3(0.0, 0.0, 0.045);
uniform vec3 horizon_color : source_color = vec3(0.008, 0.014, 0.07);
uniform float horizon_top = -600.0;
uniform float horizon_depth = 900.0;
uniform vec4 horizon_glow : source_color = vec4(0.0);

varying flat vec2 view_center;

void vertex() {
	view_center = upright((inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy);
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(a, b, u.x) + (c - a) * u.y * (1.0 - u.x) + (d - b) * u.x * u.y;
}

float fbm(vec2 p, int octaves) {
	float value = 0.0;
	float amplitude = 0.5;
	float frequency = 1.0;
	for (int i = 0; i < octaves; i++) {
		value += amplitude * noise(p * frequency);
		frequency *= 2.0;
		amplitude *= 0.5;
	}
	return value;
}

vec2 milkyway_coords(vec2 sky) {
	float seed = sky_seed * 1.37 + 3.0;
	float angle = milkyway_style == 0
			? mix(-0.75, -0.25, hash(vec2(seed, 42.0)))
			: mix(0.2, 0.6, hash(vec2(seed, 12.34)));
	vec2 centre = vec2(
			380.0 + (hash(vec2(seed, 78.3)) - 0.5) * 300.0,
			-170.0 + (hash(vec2(seed, 23.7)) - 0.5) * 160.0);
	float width = 150.0 / sqrt(milkyway_scale_factor);
	vec2 d = sky - centre;
	float c = cos(angle);
	float s = sin(angle);
	return vec2(d.x * c + d.y * s, -d.x * s + d.y * c) / width;
}

float milkyway(vec2 band_pos, float band, float t) {
	if (band < 0.004) {
		return 0.0;
	}
	float seed = sky_seed * 1.37 + 3.0;
	float u = band_pos.x;
	float v = band_pos.y;
	float core = exp(-v * v * 9.0);
	float dust = fbm(vec2(u * 1.1 + seed + t * 0.004, v * 2.2 + seed * 0.7), 4);
	float lanes = smoothstep(0.35, 0.75, fbm(vec2(u * 2.3 + seed * 2.0 - t * 0.003, v * 5.0 + 4.0), 3));
	float glow = band * (0.25 + 0.95 * dust) + core * 0.35 * dust;
	glow *= 1.0 - 0.55 * lanes * core;
	if (milkyway_style == 1) {
		glow += band * pow(fbm(vec2(u * 6.0 + 37.0, v * 6.0 + seed), 3), 4.0) * 2.0;
	}
	return glow;
}

vec3 star_field(vec2 uv, float t, float band) {
	vec3 stars = vec3(0.0);
	vec2 scaled = uv * scale_factor;
	float density = star_density * 1.3 * (1.0 + band * 1.2);
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		vec2 p = scaled * (1.0 + fi * 0.4);
		vec2 cell = floor(p);
		float exists = step(1.0 - density, hash(cell + fi * 10.0));
		if (exists > 0.0) {
			float h = hash(cell);
			float brightness = hash(cell + fi) * 0.8 + 0.2;
			float twinkle = sin(t * star_twinkle_speed * (h * 5.0 + 1.0) + h * 40.0) * 0.5 + 0.5;
			brightness *= mix(0.5, 1.0, twinkle);
			float shape = 1.0 - smoothstep(0.01, 0.04 + h * 0.045, length(fract(p) - 0.5));
			vec3 tint = mix(vec3(1.0, 0.86, 0.72), vec3(0.75, 0.86, 1.0), hash(cell + vec2(3.3, 7.7)));
			stars += mix(vec3(1.0), tint, 0.6) * shape * brightness;
		}
	}
	return min(stars, vec3(1.0));
}

vec3 aurora(vec2 sky, float t) {
	if (aurora_intensity <= 0.0) {
		return vec3(0.0);
	}
	float ta = t * aurora_speed * 0.5;
	float freq = aurora_frequency / 0.379;
	vec3 glow = vec3(0.0);

	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float seed = fi * 7.31 + sky_seed * 3.17;
		float depth = 1.0 - fi * 0.25;
		float base_y = -430.0 + fi * 185.0;
		float dir = 1.0 - 2.0 * mod(fi, 2.0);

		vec2 edge_pos = vec2(sky.x * freq / (420.0 * depth) + seed * 17.3 + ta * 0.03 * dir, seed * 5.1 + ta * 0.03);
		float n0 = fbm(edge_pos, 3);
		float foot = base_y + (n0 - 0.47) * 2.0 * 110.0 * depth;
		float h = (foot - sky.y) / (300.0 * depth);
		if (h < -0.7) {
			continue;
		}

		float lit = smoothstep(0.26, 0.56, fbm(vec2(sky.x / (700.0 * depth) + seed * 9.1 - ta * 0.025 * dir, seed + ta * 0.04), 2));
		lit *= mix(0.55, 1.0, depth);
		if (lit <= 0.0) {
			continue;
		}

		float n1 = fbm(edge_pos + vec2(0.06, 0.0), 3);
		float fold = clamp(abs(n1 - n0) * 15.0, 0.0, 1.0);

		float lean = (hash(vec2(seed, 4.2)) - 0.5) * 0.35;
		float rx = (sky.x + (foot - sky.y) * lean) / (7.0 * depth) + ta * 2.0 * dir;
		float ray = noise(vec2(rx, seed * 3.7 + ta * 0.5)) * 0.6 + noise(vec2(rx * 2.3, seed * 8.3 + ta * 0.8)) * 0.4;
		float reach = mix(0.45, 1.7, noise(vec2(rx * 0.17 + 3.0, seed * 1.9 + ta * 0.3)));

		float hr = max(h, 0.0) / reach;
		float edge = smoothstep(-0.05, 0.04, h);
		float body = edge * exp(-hr * 2.6);
		float streak = mix(mix(0.6, 1.0, ray), ray * ray * 1.25, smoothstep(0.0, 0.45, hr));
		float crown = edge * exp(-hr * 1.25) * smoothstep(0.05, 0.5, hr) * mix(0.35, 1.0, ray) * 0.4;
		float halo = exp(-abs(h) * 6.0) * 0.16;

		float low = (body * streak * (1.0 + fold * 1.4) + halo) * lit;
		float tint = smoothstep(0.0, 0.5, hr);
		glow += (aurora_color2.rgb * (1.0 - tint) + aurora_color1.rgb * tint * 1.2) * low;
		glow += aurora_color1.rgb * crown * lit;
		glow += vec3(0.55, 0.75, 0.6) * low * low * 0.35;
	}
	return glow * aurora_intensity * 0.7;
}

float shooting_stars(vec2 view, float now) {
	if (shooting_star_chance <= 0.0) {
		return 0.0;
	}
	float show = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float period = 11.0 + fi * 6.0;
		float local = now / period + fi * 0.37 + sky_seed;
		float turn = floor(local);
		float life = fract(local) * period * shooting_star_speed / 0.9;
		vec2 id = vec2(turn, fi * 17.0 + 5.0);
		if (life >= 1.0 || hash(id + 0.5) > shooting_star_chance * 0.35) {
			continue;
		}
		float angle = mix(0.25, 0.9, hash(id + 1.5));
		float side = hash(id + 2.5) < 0.5 ? -1.0 : 1.0;
		vec2 dir = vec2(cos(angle) * side, sin(angle));
		vec2 start = vec2(mix(-380.0, 380.0, hash(id + 3.5)), mix(-230.0, 40.0, hash(id + 4.5)));
		vec2 head = start + dir * mix(160.0, 300.0, hash(id + 5.5)) * life;
		vec2 to = view - head;
		float behind = dot(to, -dir);
		float across = length(to + dir * behind);
		float fade = sin(life * PI);
		float tail = mix(35.0, 70.0, hash(id + 6.5)) * fade + 1.0;
		float trail = (1.0 - smoothstep(0.0, 1.3, across)) * step(0.0, behind) * (1.0 - smoothstep(0.0, tail, behind));
		show = max(show, trail * fade);
	}
	return show;
}

void fragment() {
	float now = sky_time >= 0.0 ? sky_time : TIME;
	float t = now * time_scale;

	vec2 world = sky_rect.xy + UV * sky_rect.zw;
	vec2 sky = world - view_center * parallax_strength;
	sky.y -= backdrop_height * (1.0 - parallax_strength);

	float horizon = clamp((sky.y - horizon_top) / horizon_depth, 0.0, 1.0);
	vec3 color = mix(zenith_color, horizon_color, horizon);
	float glow = horizon_glow.a * horizon * horizon * horizon;
	color += horizon_glow.rgb * glow;

	vec2 band_pos = milkyway_coords(sky);
	float band = milkyway_intensity > 0.0 ? exp(-band_pos.y * band_pos.y * 2.2) : 0.0;

	color += star_field((sky - sky_rect.xy) / sky_rect.z, t, band) * star_color.rgb * (1.0 - glow);
	color += milkyway_color.rgb * milkyway(band_pos, band, t) * milkyway_intensity * 0.34;
	color += aurora(sky, t);
	color += vec3(1.0) * shooting_stars(world - view_center, now);

	COLOR = vec4(color, 1.0);
}
