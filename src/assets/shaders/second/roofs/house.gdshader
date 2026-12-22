shader_type canvas_item;
// rooms cut open, lit by the lamp that hangs in each and outside by the storm, both keep their place in the world while the house turns

const float BAYER[16] = { 0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0 };
const float LAMP_DEEP = 36.0;
const float STORM_RISE = 0.55;
const float LAMP_THICK = 30.0;
const float STORM_THICK = 60.0;

// red and green: where it faces, blue: how deep it lies, no red is a light of its own
uniform sampler2D shape : filter_nearest;
uniform int rooms = 2;
// px from the middle to the outside of its walls
uniform float half_width = 184.0;
// px of the house and how strong, one for every room
uniform vec3 lamps[9];
uniform vec2 storm = vec2(-0.56, -0.62);
uniform float reach = 70.0;
uniform float tones = 10.0;
uniform vec3 shade = vec3(0.060, 0.115, 0.088);
uniform vec3 cold = vec3(0.20, 0.43, 0.30);
uniform vec3 warm = vec3(0.78, 0.58, 0.30);
uniform float glow = 0.62;

float depth_at(vec2 uv) {
	vec4 there = texture(shape, uv);
	return there.a < 0.5 ? 200.0 : there.b * 127.5 - 20.0;
}

float hidden(vec2 uv, vec2 px, float deep, vec3 way, int steps, float thick, float shift) {
	float dark = 0.0;
	for (int i = 0; i < steps; i++) {
		float far = (float(i) + shift) / float(steps);
		float over = deep - way.z * far - depth_at(uv + way.xy * far * px);
		dark = max(dark, over < thick ? clamp((over - 2.0) / 3.0, 0.0, 1.0) : 0.0);
	}
	return dark;
}

void fragment() {
	vec2 place = floor(UV / TEXTURE_PIXEL_SIZE);
	vec2 uv = (place + 0.5) * TEXTURE_PIXEL_SIZE;
	vec4 paint = texture(TEXTURE, uv);
	vec4 faces = texture(shape, uv);
	vec2 here = place + 0.5 - 0.5 / TEXTURE_PIXEL_SIZE;
	float shift = (BAYER[int(mod(place.y, 4.0)) * 4 + int(mod(place.x, 4.0))] + 0.5) / 16.0;
	vec3 light = vec3(glow);
	if (faces.r > 0.0) {
		vec3 way = vec3((faces.rg * 255.0 - 1.0) / 127.0 - 1.0, 0.0);
		way.z = sqrt(max(1.0 - dot(way.xy, way.xy), 0.0));
		float deep = faces.b * 127.5 - 20.0;
		bool indoors = max(abs(here.x), abs(here.y)) < half_width;
		float lit = 0.0;
		float share = deep < 4.0 ? 0.55 : 0.30;
		if (indoors) {
			ivec2 room = clamp(ivec2((here / half_width * 0.5 + 0.5) * float(rooms)), ivec2(0), ivec2(rooms - 1));
			vec3 lamp = lamps[room.y * rooms + room.x];
			vec3 to = vec3(lamp.xy - here, deep - LAMP_DEEP);
			float far = length(to) + 0.001;
			lit = (max(dot(way, to / far), 0.0) * 0.88 + 0.12) * lamp.z / (1.0 + far * far / (reach * reach));
			lit *= 1.0 - 0.8 * hidden(uv, TEXTURE_PIXEL_SIZE, deep, to, 9, LAMP_THICK, shift);
		} else {
			share = 1.7 - 1.4 * hidden(uv, TEXTURE_PIXEL_SIZE, deep, vec3(storm, STORM_RISE) * 46.0, 7, STORM_THICK, shift);
		}
		float rain = max(dot(way, vec3(storm, STORM_RISE)), 0.0) * share;
		light = shade + cold * floor(rain * tones + shift) / tones + warm * floor(lit * tones + shift) / tones;
	}
	COLOR = vec4(paint.rgb * light, paint.a);
}
