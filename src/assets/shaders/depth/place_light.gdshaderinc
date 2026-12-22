// one directional light per place, it comes in through the open front of the world
uniform sampler2D front_mask : filter_linear;
uniform vec2 front_origin;
uniform float front_cell = 16.0;
// depth of the back of the front blocks
uniform float front_depth = 0.136;
// px a shadow moves sideways and down per unit of depth
uniform vec2 light_slope = vec2(0.0, 1.0);
uniform vec3 light_tint : source_color = vec3(1.0);
uniform vec3 shade_tint : source_color = vec3(1.0);
uniform vec3 haze_light : source_color = vec3(0.0);
uniform vec3 haze_shade : source_color = vec3(0.0);
uniform float haze_density = 0.9;
// world heights between which mist thickens, it glows like haze in the light
uniform vec2 mist_span = vec2(1e6, 2e6);
uniform float mist_density = 0.0;
uniform float light_soft = 0.12;
// how the light is cut into beams, one row, across the way it falls
uniform sampler2D beams : filter_linear, repeat_enable, hint_default_white;
uniform float beams_span = 512.0;
uniform float beams_floor = 0.0;
// px they wander to and fro
uniform float beams_drift = 0.0;
// middle and size of whoever plays, he throws a shadow like everything else
uniform vec3 figure = vec3(1e6, 1e6, 0.0);

const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
const int AIR_STEPS = 6;
const int BLOCK_STEPS = 5;

float dither(vec2 pixel) {
	ivec2 cell = ivec2(mod(pixel, 4.0));
	return (BAYER[cell.y * 4 + cell.x] + 0.5) / 16.0;
}

float stepped(float value, float levels, float threshold) {
	return clamp(floor(value * levels + threshold) / levels, 0.0, 1.0);
}

float depth_of(float scale) {
	return 1.0 / scale - 1.0;
}

float front_cover(vec2 at) {
	return texture(front_mask, (at - front_origin) / front_cell / vec2(textureSize(front_mask, 0))).r;
}

float beam_at(vec2 at) {
	vec2 across = normalize(vec2(light_slope.y, -light_slope.x));
	float place = dot(at, across) + beams_drift * sin(TIME * 0.17);
	return mix(beams_floor, 1.0, texture(beams, vec2(place / beams_span, 0.5)).r);
}

// 1 where the light reaches a point, the blocks shadow with their whole thickness
float light_at(vec2 at, float depth) {
	float cover = 0.0;
	for (int i = 0; i <= BLOCK_STEPS; i++) {
		cover = max(cover, front_cover(at - light_slope * max(depth - front_depth * float(i) / float(BLOCK_STEPS), 0.0)));
	}
	float soft = light_soft * (0.5 + depth);
	float lit = 1.0 - smoothstep(0.5 - soft, 0.5 + soft, cover);
	float away = length((at - light_slope * depth - figure.xy) * vec2(1.0, 0.65));
	return lit * smoothstep(figure.z - 12.0 * depth, figure.z + 12.0 * depth, away) * beam_at(at);
}

// share of the way to a depth that lies in the light, offset is from the view centre
float air_light(vec2 center, vec2 offset, float depth) {
	float sum = 0.0;
	for (int i = 0; i < AIR_STEPS; i++) {
		float d = depth * (float(i) + 0.5) / float(AIR_STEPS);
		vec2 at = center + offset * (1.0 + d);
		sum += (1.0 - smoothstep(0.2, 0.8, front_cover(at - light_slope * d))) * beam_at(at);
	}
	return sum / float(AIR_STEPS);
}

float mist_at(vec2 at) {
	return smoothstep(mist_span.x, mist_span.y, at.y);
}

vec3 through_air(vec3 color, float depth, float air, float mist) {
	return mix(color, mix(haze_shade, haze_light, max(air, mist)), 1.0 - exp(-(haze_density + mist_density * mist) * depth));
}
