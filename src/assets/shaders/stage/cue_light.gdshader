shader_type canvas_item;
render_mode unshaded, blend_add;
// a round light from above, its pool on the boards says stand here

// px down to the boards, half its width up there and down here
uniform float falls = 352.0;
uniform float narrow = 26.0;
uniform float wide = 32.0;
uniform vec3 tint : source_color = vec3(1.0, 0.89, 0.66);
uniform float power : hint_range(0.0, 1.0) = 0.3;
uniform float dust : hint_range(0.0, 1.0) = 0.3;

varying vec2 at;
varying float shown;

void vertex() {
	at = VERTEX;
	shown = COLOR.a;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 p = floor(at) + 0.5;
	float down = p.y / falls;
	float off = abs(p.x) / mix(narrow, wide, down);
	float edge = smoothstep(1.0, 0.72, off);
	float light = power * edge * (0.72 + 0.28 * down) * (0.6 + 0.4 * exp(-off * off * 4.0));
	vec2 grain = floor(p + vec2(4.0 * sin(TIME * 0.4 + p.y * 0.03), -TIME * 3.0));
	float mote = step(0.996, hash(grain)) * (0.5 + 0.5 * sin(TIME * 1.7 + hash(grain.yx) * 20.0));
	vec2 pool = vec2(p.x / (wide + 5.0), (p.y - falls) / 4.0);
	float lies = 0.62 * smoothstep(1.0, 0.45, length(pool));
	COLOR = vec4(tint, (step(p.y, falls) * (light + mote * dust * edge) + lies) * shown);
}
