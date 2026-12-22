// one lamp and the glow from far below
// in the canvas it hangs in, z towards the viewer
uniform vec3 lamp = vec3(0.0, 0.0, 70.0);
uniform vec3 lamp_color : source_color = vec3(1.0, 0.78, 0.52);
uniform float lamp_power = 1.0;
// how well this thing takes its light
uniform float gain = 1.0;
uniform float lamp_reach = 300.0;
uniform vec3 deep_color : source_color = vec3(0.86, 0.3, 0.16);
uniform float deep_power = 0.55;
// heights between which it fades, gone at x
uniform vec2 deep_span = vec2(-1200.0, 300.0);
uniform vec3 night : source_color = vec3(0.10, 0.11, 0.15);
uniform float light_steps = 9.0;

const float LAMP_BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

float lamp_dither(vec2 texel) {
	ivec2 cell = ivec2(mod(texel, 4.0));
	return (LAMP_BAYER[cell.y * 4 + cell.x] + 0.5) / 16.0;
}

vec3 facing_viewer(vec2 packed) {
	vec2 flat_part = packed * 2.0 - 1.0;
	return vec3(flat_part, sqrt(max(1.0 - dot(flat_part, flat_part), 0.0)));
}

vec3 lamplight(vec2 at, float depth, vec3 normal, float threshold) {
	vec3 way = lamp - vec3(at, depth);
	float far = length(way);
	float near = max(1.0 - far / lamp_reach, 0.0);
	float direct = lamp_power * gain * near * near * (1.0 + 1.6 * near) * max(dot(normal, way / far) * 0.88 + 0.12, 0.0);
	float below = deep_power * smoothstep(deep_span.x, deep_span.y, at.y) * max(dot(normal, vec3(0.0, 0.94, 0.34)), 0.0);
	direct = floor(direct * light_steps + threshold) / light_steps;
	below = floor(below * light_steps + threshold) / light_steps;
	return night * (0.55 + 0.45 * normal.z) + lamp_color * direct + deep_color * below;
}
