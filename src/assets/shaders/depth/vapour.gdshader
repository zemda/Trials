shader_type canvas_item;
render_mode unshaded;

instance uniform float amount = 1.0;
// 1 rises from the lower edge, -1 hangs from the upper one
instance uniform float side = 1.0;
uniform vec3 tone : source_color = vec3(0.46, 0.31, 0.15);
uniform float dense = 0.5;
uniform float drift = 7.0;

varying vec2 at;

float dot_at(vec2 cell) {
	return fract(sin(dot(cell, vec2(41.3, 289.1))) * 4375.85);
}

float cloud(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = p - cell;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dot_at(cell), dot_at(cell + vec2(1.0, 0.0)), f.x), mix(dot_at(cell + vec2(0.0, 1.0)), dot_at(cell + 1.0), f.x), f.y);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 p = floor(at) + 0.5;
	float height = side > 0.0 ? 1.0 - UV.y : UV.y;
	float thick = 0.65 * cloud(vec2(p.x + TIME * drift, p.y * 2.6) / 74.0) + 0.35 * cloud(vec2(p.x - TIME * drift * 1.7, p.y * 2.2 + 50.0) / 27.0);
	float lies = smoothstep(1.0, 0.0, height / (0.35 + 0.65 * thick)) * smoothstep(0.0, 0.10, height);
	COLOR = vec4(tone, floor(lies * thick * dense * amount * 24.0 + 0.5) / 24.0);
}
