shader_type canvas_item;
render_mode unshaded, blend_add;

// A shaft of moonlight in a rectangle, between bars it falls in stripes. A little dust sinks through it.

// px of the rectangle, and how far the foot of the light is off its top
instance uniform vec2 size = vec2(64.0, 128.0);
instance uniform float slant = 0.0;
// px from bar to bar and of a bar, 0 for none
instance uniform vec2 bars = vec2(0.0);
instance uniform float strength : hint_range(0.0, 1.0) = 0.3;
// what is left of it at its foot
instance uniform float foot : hint_range(0.0, 1.0) = 0.0;

uniform vec3 moon : source_color = vec3(0.62, 0.80, 0.86);
uniform float soft : hint_range(0.0, 0.5) = 0.4;
// px of the field in which there is one grain, and px a second it sinks
const float FIELD = 13.0;
const float SINKS = 5.0;

varying vec2 px;
varying flat vec2 corner;

void vertex() {
	px = VERTEX;
	corner = MODEL_MATRIX[3].xy;
}

vec2 some(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.xx + p.yz) * p.zy);
}

void fragment() {
	vec2 at = floor(px) + 0.5;
	float down = at.y / size.y;
	float from_edge = at.x - max(-slant, 0.0) - slant * down;
	float across = from_edge / (size.x - abs(slant));
	float light = smoothstep(0.0, soft, across) * smoothstep(1.0, 1.0 - soft, across) * mix(1.0, foot, sqrt(down)) * smoothstep(1.0, 0.8, down);
	if (bars.x > 0.0) {
		// the stripes run into each other further down
		light *= mix(step(bars.y, mod(from_edge, bars.x)), 0.6, smoothstep(0.0, 0.5, down));
	}
	vec2 grain = at + corner - vec2(0.0, SINKS * TIME);
	vec2 cell = floor(grain / FIELD);
	vec2 one = some(cell);
	float dust = step(length(floor(grain - (cell + 0.15 + 0.7 * one) * FIELD)), 0.5) * step(0.45, one.x);
	COLOR = vec4(moon * light * (strength + dust * 0.45), 1.0);
}
