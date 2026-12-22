// one directional light per place, it comes in through the open front of the world
// a texel per cell: red the blocks, green the back wall behind them with its windows open, blue the wall without them
uniform sampler2D front_mask : filter_linear, hint_default_black;
uniform vec2 front_origin;
uniform float front_cell = 16.0;
// depth of the back of the front blocks
uniform float front_depth = 0.136;
// depth of the back of the wall, what lies deeper is in its shadow
uniform float wall_depth = 1e6;
// player, creatures and things in the play plane, one texel is one world pixel
uniform sampler2D shapes : filter_linear, repeat_disable, hint_default_transparent;
uniform vec2 shapes_base;
// px a shadow moves sideways and down per unit of depth
uniform vec2 light_slope = vec2(0.0, 1.0);
uniform vec3 light_tint : source_color = vec3(1.0);
uniform vec3 shade_tint : source_color = vec3(1.0);
// what is left of the light at the height the view is at
uniform vec3 daylight = vec3(1.0);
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

const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
const int AIR_STEPS = 6;
const int BLOCK_STEPS = 5;
// px at the edges of a drawn picture where the shadows from it fade
const float PICTURE_EDGE = 24.0;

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

vec3 front_at(vec2 at) {
	return texture(front_mask, (at - front_origin) / front_cell / vec2(textureSize(front_mask, 0))).rgb;
}

float beam_at(vec2 at) {
	vec2 across = normalize(vec2(light_slope.y, -light_slope.x));
	float place = dot(at, across) + beams_drift * sin(TIME * 0.17);
	return mix(beams_floor, 1.0, texture(beams, vec2(place / beams_span, 0.5)).r);
}

// two points of a blur, their opposites belong to it too, the wider the gap behind what throws a shadow the softer
vec4 spread(float gap, float threshold) {
	vec2 wide = vec2(cos(threshold * TAU), sin(threshold * TAU)) * (0.5 + 5.0 * gap);
	return vec4(wide, 0.5 * vec2(-wide.y, wide.x));
}

vec4 alphas(sampler2D picture, vec2 at, vec4 blur) {
	vec2 size = vec2(textureSize(picture, 0));
	return vec4(textureLod(picture, (at + blur.xy) / size, 0.0).a, textureLod(picture, (at - blur.xy) / size, 0.0).a,
		textureLod(picture, (at + blur.zw) / size, 0.0).a, textureLod(picture, (at - blur.zw) / size, 0.0).a);
}

// 1 inside of a picture, goes to 0 at its edges
float inside(sampler2D picture, vec2 at) {
	vec2 edge = min(at, vec2(textureSize(picture, 0)) - at);
	return clamp(min(edge.x, edge.y) / PICTURE_EDGE, 0.0, 1.0);
}

// eight points that stay where they are, turned ones cut the shadow of a rail into dots
float shape_cover(vec2 at, float depth) {
	vec2 from = at - light_slope * depth - shapes_base;
	float softer = max(light_soft - 0.2, 0.0);
	float wide = 0.5 + 5.0 * depth + 24.0 * softer;
	vec4 near = alphas(shapes, from, vec4(0.35, 0.35, -0.35, 0.35) * wide);
	vec4 far = alphas(shapes, from, vec4(1.0, 0.0, 0.0, 1.0) * wide);
	return smoothstep(0.35 - softer, 0.65 + softer, dot(near + far, vec4(0.125))) * inside(shapes, from);
}

// 1 where the light reaches a point, the blocks shadow with their whole thickness
float light_at(vec2 at, float depth) {
	float cover = 0.0;
	for (int i = 0; i <= BLOCK_STEPS; i++) {
		cover = max(cover, front_at(at - light_slope * max(depth - front_depth * float(i) / float(BLOCK_STEPS), 0.0)).r);
	}
	if (depth > wall_depth) {
		cover = max(cover, front_at(at - light_slope * (depth - front_depth)).g);
	}
	float soft = light_soft * (0.5 + depth);
	return min(1.0 - smoothstep(0.5 - soft, 0.5 + soft, cover), 1.0 - shape_cover(at, depth)) * beam_at(at);
}

// share of the way to a depth that lies in the light, offset is from the view centre
float air_light(vec2 center, vec2 offset, float depth) {
	float sum = 0.0;
	for (int i = 0; i < AIR_STEPS; i++) {
		float d = depth * (float(i) + 0.5) / float(AIR_STEPS);
		vec2 at = center + offset * (1.0 + d);
		float cover = front_at(at - light_slope * d).r;
		if (d > wall_depth) {
			cover = max(cover, front_at(at - light_slope * (d - front_depth)).g);
		}
		sum += (1.0 - smoothstep(0.2, 0.8, cover)) * beam_at(at);
	}
	return sum / float(AIR_STEPS);
}

float mist_at(vec2 at) {
	return smoothstep(mist_span.x, mist_span.y, at.y);
}

vec3 through_air(vec3 color, float depth, float air, float mist) {
	return mix(color, mix(haze_shade, haze_light * daylight, max(air, mist)), 1.0 - exp(-(haze_density + mist_density * mist) * depth));
}
