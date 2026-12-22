shader_type canvas_item;
render_mode blend_add;
// what a head pushes before it: light that runs ahead, slime that hops

uniform vec4 light : source_color = vec4(0.78, 0.74, 0.96, 1.0);
uniform float wide = 48.0;
uniform float span = 320.0;
uniform float dash = 26.0;
uniform float runs = 210.0;
uniform float cell = 7.0;
uniform float hop = 19.0;
uniform float wet = 1.0;

varying vec2 place;
varying float near;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	near = COLOR.a;
}

void fragment() {
	float down = dFdy(UV.y) < 0.0 ? 0.5 - UV.y : UV.y - 0.5;
	float y = floor(down * wide);
	float along = floor(UV.x * span);
	float at = fract((along - TIME * runs) / dash);
	float bar = step(0.52, at) * (0.35 + 0.65 * at) * step(abs(y + 1.5), 2.0 + near);
	float glow = near * near * exp(-abs(y) * 0.16) * 0.34;
	float x = floor(place.x);
	float drops = 0.0;
	for (int i = 0; i < 2; i++) {
		float c = floor(x / cell) + float(i) * 311.0;
		float r = hash(c);
		float t = fract(TIME * (1.7 + 0.9 * hash(c + 5.0)) + r);
		float high = hop * near * (0.45 + 0.55 * hash(c + 9.0)) * 4.0 * t * (1.0 - t);
		float px = mod(x, cell) - 1.0 - floor(hash(c + 3.0) * (cell - 3.0));
		drops += step(0.0, px) * step(px, 1.0) * step(abs(y + high + 2.0), 1.4) * step(r * 0.8, near);
	}
	COLOR = vec4(light.rgb * (bar * (0.25 + 0.75 * near) + glow + min(drops, 1.0) * 0.9 * wet), step(0.02, near));
}
