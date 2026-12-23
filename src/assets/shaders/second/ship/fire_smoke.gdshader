shader_type canvas_item;
render_mode unshaded;
// puffs of smoke that leave a fire: each swells on its way, tears and is gone

uniform float clock = 0.0;
// two soft clouds without a seam, the small one is green
uniform sampler2D billows : filter_linear, repeat_enable;
// seconds from the fire to nothing
uniform float life = 1.5;
// px it gets in that time, and how far beside it
uniform vec2 way = vec2(120.0, -60.0);
uniform vec2 spread = vec2(20.0, 14.0);
// px across, new and at its end
uniform vec2 widths = vec2(18.0, 58.0);
// where the fire is, from a puff
uniform vec2 fire = vec2(-1.0, 0.3);
// how far its edge breaks up
uniform float thin = 0.3;

const vec3 TONES[6] = {vec3(0.06, 0.049, 0.045), vec3(0.092, 0.071, 0.061), vec3(0.135, 0.099, 0.08), vec3(0.2, 0.138, 0.1), vec3(0.34, 0.19, 0.105), vec3(0.54, 0.27, 0.11)};

varying vec2 texel;
varying flat vec4 own;

void vertex() {
	vec4 luck = INSTANCE_CUSTOM;
	float age = fract(clock / life + luck.x);
	float slowed = age * (2.0 - age);
	float width = mix(widths.x, widths.y, slowed) * (0.7 + 0.6 * luck.w);
	texel = (UV - 0.5) * width;
	VERTEX = texel + floor(way * slowed * (0.6 + 0.8 * luck.y) + spread * (luck.zw - 0.5) * 2.0 * age);
	own = vec4(age, width, luck.y * 7.0, luck.z * 5.0);
}

float bayer(vec2 at) {
	ivec2 c = ivec2(mod(at, 4.0));
	const float order[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};
	return (order[c.y * 4 + c.x] + 0.5) / 16.0;
}

void fragment() {
	vec2 at = floor(texel) + 0.5;
	float age = own.x;
	vec2 cloud = at / 74.0 + own.zw - fire * age * 0.2;
	float puff = mix(texture(billows, cloud).r, texture(billows, cloud * 2.0).g, 0.4);
	float full = 1.0 - length(at) * 2.0 / own.y;
	float order = bayer(at);
	if (full + (puff - 0.5) * 0.8 < 0.08 + 0.8 * age * age + thin * order) {
		discard;
	}
	float under = texture(billows, cloud + normalize(fire) * 0.07).r;
	float lit = 0.34 + 1.6 * (puff - under) + 0.4 * exp(-age * 4.0) + 0.3 * dot(at, normalize(fire)) * 2.0 / own.y;
	COLOR = vec4(TONES[int(clamp(floor(lit * 5.0 + order), 0.0, 5.0))], 1.0);
}
