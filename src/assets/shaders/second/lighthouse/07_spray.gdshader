shader_type canvas_item;
render_mode unshaded, skip_vertex_transform;
// the sea in the air when the wave hits the tower, all that is solid stands in front of it

uniform vec2 around = vec2(0.0);
// how much of it there is, where it flies and for how long already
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
	vec2 p = floor((at - pivot) / grain);
	// thickest where it comes from
	float thick = spray * smoothstep(0.75, -0.55, dot(at - 0.5, drift));
	float wet = max(drops(p, 2.0, 900.0, thick), drops(p + 300.0, 1.0, 620.0, thick));
	COLOR = vec4(0.62, 0.86, 0.75, wet * spray * (0.35 + 0.4 * hash(floor(p / 3.0))));
}
