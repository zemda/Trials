shader_type canvas_item;

uniform vec4 base_color : source_color = vec4(0.33, 0.55, 1.0, 1.0);
uniform vec4 glow_color : source_color = vec4(0.78, 0.9, 1.0, 1.0);
uniform vec4 warning_color : source_color = vec4(1.0, 0.42, 0.62, 1.0);

uniform float line_height : hint_range(1.0, 10.0) = 8.0;
uniform float glow_intensity : hint_range(0.5, 5.0) = 1.0;
uniform float glow_width : hint_range(0.01, 0.3) = 0.3;
uniform float pulse_speed : hint_range(0.1, 5.0) = 1.5;
uniform float shimmer_speed : hint_range(0.1, 5.0) = 0.5;

uniform float fragile : hint_range(0.0, 1.0) = 0.0;
uniform float highlight : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float warning : hint_range(0.0, 1.0) = 0.0;
uniform float spot_x = -100.0;

const float SHIMMER_PERIOD = 40.0;

varying float along;
varying vec4 tint;

void vertex() {
	along = VERTEX.x;
	tint = COLOR;
}

void fragment() {
	vec4 art = texture(TEXTURE, UV);
	float accent = step(0.25, art.b - art.r);

	float x = floor(along) + 0.5;
	float pulse = 0.9 + 0.1 * sin(TIME * pulse_speed);
	float travel = mod(x - TIME * shimmer_speed * 24.0, SHIMMER_PERIOD) - SHIMMER_PERIOD * 0.5;
	float shimmer = smoothstep(line_height * 0.5, 0.0, abs(travel)) * (1.0 - fragile);
	float spot = smoothstep(glow_width * 10.0, 0.5, abs(x - spot_x)) * highlight;
	float blink = step(0.5, fract(TIME * 9.0));
	float flicker = mix(1.0, 0.5 + 0.5 * blink, warning);
	float white = step(0.9, min(art.r, min(art.g, art.b)));

	vec3 lit = base_color.rgb * pulse * mix(1.0, 0.7, fragile);
	lit = mix(lit, glow_color.rgb, clamp((0.6 * shimmer + 0.4 * highlight + spot) * glow_intensity, 0.0, 1.0));
	lit = mix(lit, warning_color.rgb, warning) * flicker;
	lit = mix(lit * art.b, vec3(1.0), max(art.r - 0.3, 0.0));

	vec3 color = mix(art.rgb, lit, accent);
	color = mix(color, warning_color.rgb, warning * white * (0.25 + 0.45 * blink));
	color = mix(color, vec3(1.0), flash * mix(0.3, 1.0, accent));
	COLOR = vec4(color, art.a) * tint;
}
