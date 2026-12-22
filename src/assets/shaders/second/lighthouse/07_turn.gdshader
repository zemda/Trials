shader_type canvas_item;
render_mode unshaded, skip_vertex_transform, blend_disabled;
// what is seen, turned around him: the tower goes over. Nothing but a round of light holds while it turns

uniform sampler2D seen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec2 around = vec2(0.0);
// clockwise, radians
uniform float lean = 0.0;
// how far the light reaches, px
uniform float lit = 4000.0;
// how much sea is in the air, where it flies and for how long already
uniform float spray = 0.0;
uniform vec2 drift = vec2(0.0, -1.0);
uniform float clock = 0.0;

varying vec2 at;
varying flat vec2 pivot;
varying flat vec2 grain;

void vertex() {
	mat4 to_view = SCREEN_MATRIX * CANVAS_MATRIX;
	pivot = (to_view * vec4(around, 0.0, 1.0)).xy * 0.5 + 0.5;
	grain = vec2(length(to_view[0].xy), length(to_view[1].xy)) * 0.5;
	at = UV;
	VERTEX = (inverse(to_view) * vec4(UV * 2.0 - 1.0, 0.0, 1.0)).xy;
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float drops(vec2 p, float wide, float fast, float thick) {
	vec2 q = vec2(dot(p, drift), dot(p, vec2(-drift.y, drift.x)));
	float row = floor(q.y / wide);
	float run = q.x - clock * fast * (0.7 + 0.6 * hash(vec2(row, 4.0))) + 900.0 * hash(vec2(row, 9.0));
	float cell = floor(run / 90.0);
	float long = 0.08 + 0.5 * hash(vec2(row, cell));
	return step(fract(run / 90.0), long) * step(1.0 - 0.5 * thick, hash(vec2(cell, row + 17.0)));
}

void fragment() {
	vec2 off = (at - pivot) / grain;
	float c = cos(lean);
	float s = sin(lean);
	vec2 from = pivot + vec2(c * off.x + s * off.y, c * off.y - s * off.x) * grain;
	vec2 rim = min(from, 1.0 - from) / grain;
	float far = length(off) / lit;
	float light = exp(-far * far * far * far) * mix(1.0, smoothstep(0.0, 44.0, min(rim.x, rim.y)), smoothstep(0.0, 0.05, abs(lean)));
	vec3 tone = texture(seen, clamp(from, vec2(0.0), vec2(1.0))).rgb;
	vec2 p = floor(off);
	// thickest where it comes from
	float thick = spray * smoothstep(0.75, -0.55, dot(at - 0.5, drift));
	float wet = max(drops(p, 2.0, 900.0, thick), drops(p + 300.0, 1.0, 620.0, thick));
	tone = mix(tone, vec3(0.62, 0.86, 0.75), wet * spray * (0.35 + 0.4 * hash(floor(p / 3.0))));
	COLOR = vec4(tone * light, 1.0);
}
