shader_type canvas_item;
render_mode unshaded, blend_add;

// two beams of a lamp that turns, seen from the side: they grow towards the eye and shrink away from it
// of the quad, in px, the lamp is in the middle
uniform vec2 box = vec2(1160.0, 560.0);
uniform vec3 tint : source_color = vec3(1.0, 0.76, 0.42);
uniform float turn = 9.0;
// px, half of what a beam is wide at the lamp, how fast it opens
uniform float reach = 520.0;
uniform float width = 13.0;
uniform float opening = 0.07;
// how the lamp leans
uniform float lean = -0.27;
uniform float power : hint_range(0.0, 1.0) = 0.4;
// 1 leaves only what falls on something behind the lamp
uniform float behind : hint_range(0.0, 1.0) = 0.0;

float cone(vec2 at, float angle) {
	float side = cos(angle);
	float near = sin(angle);
	float along = at.x / (side + 0.0001);
	if (along <= 0.0) {
		return 0.0;
	}
	float size = 1.0 / max(1.0 - near * along / 900.0, 0.25);
	float half_width = (width + along * opening) * size;
	float off = abs(at.y) / half_width;
	float soft = exp(-off * off * 2.2) * exp(-along / reach * 1.6);
	return soft * mix(0.55 + 0.45 * near, max(-near, 0.0), behind) * smoothstep(0.05, 0.3, abs(side));
}

void fragment() {
	vec2 at = floor((UV - 0.5) * box) + 0.5;
	at = mat2(vec2(cos(lean), -sin(lean)), vec2(sin(lean), cos(lean))) * at;
	float angle = TIME / turn * TAU;
	float light = cone(at, angle) + cone(at, angle + PI);
	float toward = pow(abs(sin(angle)), 24.0) * (1.0 - behind);
	light += toward * exp(-length(at) / 60.0) * 0.5;
	float edge = smoothstep(0.5, 0.38, max(abs(UV.x - 0.5), abs(UV.y - 0.5)));
	// little alpha, so what is a hole in the sheet stays one
	COLOR = vec4(tint, min(light * power * edge, 0.65));
}
