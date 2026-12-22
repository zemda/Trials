shader_type canvas_item;

// s since the beat
uniform float age = 9.0;
uniform float dim : hint_range(0.0, 1.0) = 0.42;

const float RISE = 0.08;
const float HOLD = 0.25;
const float GONE = 0.7;
// it comes from below, screens per second
const float SPEED = 4.0;

void fragment() {
	float late = age - distance(SCREEN_UV, vec2(0.5, 1.1)) / SPEED;
	float beat = smoothstep(0.0, RISE, late) * (1.0 - smoothstep(HOLD, GONE, late));
	COLOR.a *= mix(dim, 1.0, beat);
}
