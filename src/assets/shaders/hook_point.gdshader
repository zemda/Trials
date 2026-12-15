shader_type canvas_item;
render_mode blend_add;

uniform vec4 base_color : source_color = vec4(0.55, 0.72, 1.0, 1.0);
uniform vec4 glow_color : source_color = vec4(0.3, 0.5, 1.0, 1.0);
uniform vec4 warning_color : source_color = vec4(1.0, 0.42, 0.62, 1.0);

uniform vec2 rect_size = vec2(14.0, 5.0);
uniform float line_height : hint_range(1.0, 10.0) = 8.0;
uniform float glow_intensity : hint_range(0.5, 5.0) = 0.5;
uniform float glow_width : hint_range(0.01, 0.3) = 0.3;
uniform float pulse_speed : hint_range(0.1, 5.0) = 1.5;
uniform float shimmer_speed : hint_range(0.1, 5.0) = 0.5;

uniform float fragile : hint_range(0.0, 1.0) = 0.0;
uniform float highlight : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float warning : hint_range(0.0, 1.0) = 0.0;
uniform float spot_x = -100.0;

const float DASH_PERIOD = 7.0;
const float DASH_LENGTH = 5.0;
const float SHIMMER_PERIOD = 40.0;

void fragment() {
	vec2 pixel = floor(UV * rect_size) + 0.5;
	float row = pixel.y - 0.5;

	float dash = mix(1.0, step(mod(pixel.x - 0.5, DASH_PERIOD), DASH_LENGTH - 0.5), fragile);
	float pulse = 0.85 + 0.15 * sin(TIME * pulse_speed);
	float travel = mod(pixel.x - TIME * shimmer_speed * 24.0, SHIMMER_PERIOD) - SHIMMER_PERIOD * 0.5;
	float shimmer = smoothstep(5.0, 0.0, abs(travel)) * 0.5;
	float spot = smoothstep(3.0, 0.5, abs(pixel.x - spot_x)) * highlight;
	float flicker = mix(1.0, 0.55 + 0.45 * step(0.5, fract(TIME * 9.0)), warning);

	vec3 core_color = mix(base_color.rgb, vec3(1.0), 0.35 * highlight + 0.6 * spot + 0.7 * flash);
	core_color = mix(core_color, warning_color.rgb, warning);
	vec3 halo_color = mix(glow_color.rgb, warning_color.rgb, warning);

	float spread = max(glow_width * line_height * 0.6, 0.4);
	float band = row < 2.5 ? 1.0 : exp(-(row - 2.5) / spread);
	float halo = band * glow_intensity * (1.0 + highlight + 2.0 * flash);
	float core = (0.75 + shimmer) * pulse + 0.4 * highlight + flash;

	vec3 color = row < 0.5 ? core_color * core * dash : halo_color * halo * mix(0.35, 1.0, dash);
	COLOR = vec4(color * flicker * base_color.a, 1.0);
}
