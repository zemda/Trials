shader_type canvas_item;
// the sea in section where the blast holds it back. Its front is the right end of the rectangle, whichever way that is turned, the water in it hangs in the world

uniform float clock = 0.0;
// from the depth to the thin edge
uniform vec4 tones[8] : source_color;
uniform vec4 crest : source_color = vec4(0.88, 1.0, 0.95, 1.0);
// px the front hangs over, and how high above the lower end of the rectangle it does
uniform float hangs_over = 0.0;
uniform float high = 480.0;
// how far the light comes in
uniform float thin = 70.0;
uniform float brightness = 1.0;
// px over which its far end comes apart
uniform float ends = 0.0;
// px it is torn along both sides, for water that falls free
uniform float frays = 0.0;

varying vec2 along;
varying vec2 world;
varying flat vec2 across;

void vertex() {
	along = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	across = abs(normalize(MODEL_MATRIX[1].xy));
}

#include "res://assets/shaders/parts/noise.gdshaderinc"
#include "res://assets/shaders/parts/bayer.gdshaderinc"

void fragment() {
	vec2 size = fwidth(along) / fwidth(UV);
	vec2 at = floor(world) + 0.5;
	float line = floor(dot(at, across));
	float run = line * 0.9 - clock * 95.0;
	float claw = 1.0 - abs(noise(vec2(run * 0.031, 3.0)) * 2.0 - 1.0);
	float ragged = 15.0 * claw * claw * claw + 7.0 * noise(vec2(run * 0.09, 8.0)) + 3.0 * noise(vec2(line * 0.4, clock * 7.0));
	float low = clamp(1.0 - (1.0 - UV.y) * size.y / high, 0.0, 1.0);
	float inside = floor((1.0 - UV.x) * size.x) - ragged - hangs_over * low * sqrt(low);
	float side = floor(min(UV.y, 1.0 - UV.y) * size.y) - frays * noise(vec2(inside * 0.07 + UV.y * 9.0, clock * 3.0));
	if (inside < 0.0 || side < 0.0 || UV.x * size.x < ends * bayer(at)) {
		discard;
	}
	// what falls down inside it, in veils and threads
	float veil = noise(vec2(at.x * 0.045 + 0.4 * noise(at * 0.02), at.y * 0.010 - clock * 0.55)) * 0.55 + noise(vec2(at.x * 0.14, at.y * 0.021 - clock * 1.1)) * 0.30 + noise(vec2(at.x * 0.43, at.y * 0.045 - clock * 2.0)) * 0.15;
	float light = exp(-inside / thin);
	float tone = 0.10 + 0.34 * veil + light * (0.16 + 0.62 * veil);
	float thread = abs(noise(vec2(at.x * 0.075 + inside * 0.012, at.y * 0.016 - clock * 0.7)) - 0.5);
	tone += (0.05 + 0.24 * light) * smoothstep(0.035, 0.0, thread);
	tone *= brightness;
	// air it has torn along
	float bubble = hash(floor(vec2(at.x, at.y + floor(clock * 70.0)) / 2.0));
	tone += step(0.965 + 0.03 * smoothstep(0.0, 46.0, inside), bubble) * 0.3 * light;
	int step_ = clamp(int(floor(tone * 8.0 + bayer(at) - 0.5)), 0, 7);
	inside = frays > 0.0 ? min(inside, side + 1.0) : inside;
	COLOR = inside < 2.0 ? crest : (inside < 4.0 ? mix(tones[7], crest, 0.35 * crest.a) : tones[step_]);
	COLOR.a = inside < 2.0 ? 1.0 : (inside < 26.0 ? 0.90 : 0.97);
}
