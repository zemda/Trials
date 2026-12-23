shader_type canvas_item;
render_mode skip_vertex_transform;

#include "res://assets/shaders/herd/fog.gdshaderinc"

// world y of the water at the play plane
uniform float water = 648.0;
// how much of the land the water has, 1 all of it
uniform float under = 0.0;
// world x and px behind the play plane of the light all ditches run to
uniform vec2 lamp_at = vec2(12700.0, 24000.0);
uniform vec3 light_color : source_color = vec3(1.0, 0.62, 0.26);
// x to the right for every px into the depth
uniform float slant = 0.46;
uniform vec3 mud_dark : source_color = vec3(0.045, 0.05, 0.052);
uniform vec3 mud_lit : source_color = vec3(0.2, 0.21, 0.19);
// world x, px behind the play plane, radius
uniform vec3 ring = vec3(0.0);
uniform float ring_shine = 0.0;

const float DITCH = 13.0;
const float FURROW = 78.0;
const float GLADE = 90.0;

varying flat float light_x;

void vertex() {
	mat4 to_world = inverse(SCREEN_MATRIX * CANVAS_MATRIX);
	vec2 a = (to_world * vec4(-1.0, -1.0, 0.0, 1.0)).xy;
	vec2 b = (to_world * vec4(1.0, 1.0, 0.0, 1.0)).xy;
	view_center = (a + b) * 0.5;
	light_x = (lamp_at.x - view_center.x) * EYE / (EYE + lamp_at.y);
	vec2 from = vec2(min(a.x, b.x), view_center.y);
	vec2 to = max(a, b);
	if (under >= 1.0) {
		// what is left is the path of the light on the water
		from.x = view_center.x + light_x - GLADE;
		to.x = view_center.x + light_x + GLADE;
	}
	world = mix(from, to, VERTEX);
	VERTEX = world;
}

// x how high the mud lies over the bed of the ditches, 0 to 1, y its side to the light, z a ditch. fine is what one px of the screen covers
vec3 land_at(vec2 there, float fine) {
	float pools = texture(fog_noise, there * vec2(0.00043, 0.0009)).r;
	float lumps = texture(fog_noise, there * vec2(0.0041, 0.0096)).r;
	float across = there.x - slant * there.y + (pools - 0.5) * 70.0 + (lumps - 0.5) * 9.0;
	float way = abs(fract(across / 610.0) - 0.5) * 610.0;
	float ditch = clamp((DITCH - way) / fine + 0.5, 0.0, 1.0) * min(1.0, 2.0 * DITCH / fine);
	float near = 1.0 - smoothstep(FURROW * 0.22, FURROW * 0.6, fine);
	float turn = across * TAU / FURROW;
	float high = 0.5 + 0.17 * sin(turn) * near + (pools - 0.5) * 1.5 + (lumps - 0.5) * 0.5;
	return vec3(max(high, 0.0) * (1.0 - ditch), 0.5 + 0.5 * cos(turn) * near, ditch);
}

void fragment() {
	vec2 at = floor(vec2(world.x - view_center.x, view_center.y - world.y)) + 0.5;
	float dots = grain(at + 400.0);
	float line = view_center.y - water;
	float size = clamp(at.y / line, 0.02, 1.6);
	vec2 there = vec2(view_center.x + at.x / size, EYE * (1.0 / size - 1.0));
	float fine = 1.0 / size - slant * EYE * line / (at.y * at.y);
	vec3 color = water_at(at, line, TIME, dots);
	float wet = 1.0;
	if (under < 1.0) {
		vec3 soil = land_at(there, fine);
		// the ditches hold the last light of the sky
		color = mix(color, fog_at(-at.y * 0.25 + 4.0, 0.0) * 1.15, soil.z * (1.0 - under));
		// the water comes from the ditches and takes the ridges last, from the left on
		float level = mix(0.16, 1.9, under) + under * (1.0 - under) * clamp((view_center.x - there.x) * 0.0012, -0.6, 0.9);
		float dry = smoothstep(level - 0.03, level + 0.05, soil.x);
		float film = smoothstep(level + 0.42, level + 0.02, soil.x);
		float gone = 1.0 - exp(-max(there.y, 0.0) / (thick * 1.15));
		float noise = shreds(vec2(there.x, there.y * 0.9), TIME * 0.7);
		float rough = texture(fog_noise, there * vec2(0.011, 0.031)).r;
		vec3 sky = fog_at(70.0, 0.0);
		vec3 mud = mix(mud_dark, mud_lit, clamp(soil.y * 0.55 + (rough - 0.5) * 0.9 + (soil.x - 0.4) * 0.3, 0.0, 1.0)) * (0.55 + 2.2 * dot(sky, vec3(0.4)));
		mud = mix(mud, fog_at(-at.y * 0.9 + 26.0, 0.0) * 0.8, film * (0.25 + 0.5 * smoothstep(0.45, 0.7, rough)));
		mud = mix(mud, fog_at(at.y, noise * 20.0), clamp(gone + noise * 0.16 * (1.0 - gone) + (dots - 0.5) * 0.05, 0.0, 1.0));
		// a pale seam where the water eats it
		float seam = (1.0 - smoothstep(0.0, 0.09, abs(soil.x - level))) * smoothstep(0.0, 0.1, under) * (1.0 - gone);
		mud += seam * 0.16;
		color = mix(color, mud, dry);
		wet = mix(1.0, 0.1 + 0.5 * film * smoothstep(0.4, 0.62, rough), dry);
	}
	// the path of the light
	float low = -at.y;
	float aside = (at.x - light_x + (texture(fog_noise, vec2(0.3, low * 0.021 - TIME * 0.03)).r - 0.5) * low * 0.22) / (2.6 + low * 0.085);
	float waves = texture(fog_noise, vec2(there.x * 0.0061, low * 0.052 - TIME * 0.05)).r;
	float glade = exp(-aside * aside) * smoothstep(230.0, 10.0, low) * smoothstep(0.34, 0.66, waves + 14.0 / (14.0 + low));
	color += light_color * glade * wet * 0.75;
	// open water has the ring of the bell itself
	if (ring_shine > 0.0 && under < 1.0) {
		float away = length(there - ring.xy) - ring.z;
		float band = exp(-away * away / (fine * fine * 5.0 + 420.0)) + 0.3 * smoothstep(-520.0, 0.0, away) * step(away, 0.0);
		color += vec3(0.8, 0.88, 0.85) * band * ring_shine * (1.0 - under) * (0.4 + 0.6 * wet) * exp(-max(there.y, 0.0) / (thick * 1.3));
	}
	color = (floor(color * 72.0 + dots * 0.8) + 0.2) / 72.0;
	COLOR = vec4(color, 1.0);
}
