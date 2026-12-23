shader_type canvas_item;
render_mode unshaded, blend_add;

// px, how far and how high to either side it shines
uniform vec2 reach = vec2(480.0, 40.0);
uniform vec3 tint : source_color = vec3(1.0, 0.92, 0.74);
uniform float power : hint_range(0.0, 1.0) = 0.34;
uniform float dust : hint_range(0.0, 1.0) = 0.22;

varying vec2 at;

void vertex() {
	at = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 p = floor(at) + 0.5;
	float far = p.x / reach.x;
	float off = abs(p.y) / mix(3.0, reach.y, min(p.x / 24.0, 1.0));
	float edge = smoothstep(1.0, 0.62, off);
	float fall = 0.10 + 0.55 * exp(-far * 3.4) + 0.35 * exp(-far * 24.0);
	float light = power * edge * fall * (0.62 + 0.38 * exp(-off * off * 5.0));
	vec2 drift = p + vec2(TIME * 2.6, TIME * 1.1 + 5.0 * sin(TIME * 0.3 + p.x * 0.02));
	vec2 grain = floor(drift);
	float mote = step(0.9965, hash(grain)) * (0.5 + 0.5 * sin(TIME * 1.7 + hash(grain.yx) * 20.0));
	COLOR = vec4(tint, light + mote * dust * edge * fall);
}
