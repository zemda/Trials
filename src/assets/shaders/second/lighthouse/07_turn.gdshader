shader_type canvas_item;
render_mode unshaded, skip_vertex_transform, blend_disabled;
// what is seen, turned around him: the tower goes over. Nothing but a round of light holds while it turns

uniform sampler2D seen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec2 around = vec2(0.0);
// clockwise, radians
uniform float lean = 0.0;
// how far the light reaches, px
uniform float lit = 4000.0;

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

void fragment() {
	vec2 off = (at - pivot) / grain;
	float c = cos(lean);
	float s = sin(lean);
	vec2 from = pivot + vec2(c * off.x + s * off.y, c * off.y - s * off.x) * grain;
	vec2 rim = min(from, 1.0 - from) / grain;
	float far = length(off) / lit;
	float light = exp(-far * far * far * far) * mix(1.0, smoothstep(0.0, 44.0, min(rim.x, rim.y)), smoothstep(0.0, 0.05, abs(lean)));
	vec3 tone = texture(seen, clamp(from, vec2(0.0), vec2(1.0))).rgb;
	COLOR = vec4(tone * light, 1.0);
}
